/* Reload ~/.config/gtk-3.0/gtk.css in running GTK3 apps after a theme switch.
 * GTK3 reads the user stylesheet once at startup, so swapping colors.css
 * otherwise leaves windows such as Thunar on the old palette.
 */
#include <gtk/gtk.h>

static GtkCssProvider *provider;
static GFileMonitor *config_monitor;
static GFileMonitor *target_monitor;
static GFileMonitor *target_dir_monitor;
static guint reload_id;
static gchar *watched_target;

static void schedule_reload(void);
static void rearm_target_monitors(void);

static gboolean
reload_css(gpointer data)
{
	GdkScreen *screen;
	gchar *path;

	(void)data;
	reload_id = 0;

	screen = gdk_screen_get_default();
	if (screen == NULL)
		return G_SOURCE_REMOVE;

	if (provider != NULL) {
		gtk_style_context_remove_provider_for_screen(screen, GTK_STYLE_PROVIDER(provider));
		g_clear_object(&provider);
	}

	path = g_build_filename(g_get_user_config_dir(), "gtk-3.0", "gtk.css", NULL);
	if (g_file_test(path, G_FILE_TEST_EXISTS)) {
		provider = gtk_css_provider_new();
		gtk_css_provider_load_from_path(provider, path, NULL);
		gtk_style_context_add_provider_for_screen(
			screen,
			GTK_STYLE_PROVIDER(provider),
			GTK_STYLE_PROVIDER_PRIORITY_USER + 1);
	}
	g_free(path);
	rearm_target_monitors();
	return G_SOURCE_REMOVE;
}

static void
schedule_reload(void)
{
	if (reload_id != 0)
		g_source_remove(reload_id);
	reload_id = g_timeout_add(80, reload_css, NULL);
}

static gboolean
name_is_interesting(GFile *file)
{
	gchar *base;
	gboolean interesting;

	if (file == NULL)
		return FALSE;
	base = g_file_get_basename(file);
	interesting = g_strcmp0(base, "colors.css") == 0 || g_strcmp0(base, "gtk.css") == 0;
	g_free(base);
	return interesting;
}

static void
on_config_changed(GFileMonitor *file_monitor,
		  GFile *file,
		  GFile *other_file,
		  GFileMonitorEvent event_type,
		  gpointer user_data)
{
	(void)file_monitor;
	(void)event_type;
	(void)user_data;

	/* ln -sfn creates a temp name, then renames it onto colors.css.
	 * The rename event reports the temp name in file and colors.css in other_file. */
	if (!name_is_interesting(file) && !name_is_interesting(other_file))
		return;
	schedule_reload();
}

static void
on_target_changed(GFileMonitor *file_monitor,
		  GFile *file,
		  GFile *other_file,
		  GFileMonitorEvent event_type,
		  gpointer user_data)
{
	(void)file_monitor;
	(void)file;
	(void)other_file;
	(void)event_type;
	(void)user_data;
	schedule_reload();
}

static void
rearm_target_monitors(void)
{
	gchar *link_path;
	gchar *resolved;
	gchar *dir;
	GFile *gfile;

	link_path = g_build_filename(g_get_user_config_dir(), "gtk-3.0", "colors.css", NULL);
	resolved = g_file_read_link(link_path, NULL);
	if (resolved == NULL) {
		if (g_file_test(link_path, G_FILE_TEST_EXISTS))
			resolved = g_strdup(link_path);
	} else if (!g_path_is_absolute(resolved)) {
		gchar *parent = g_path_get_dirname(link_path);
		gchar *joined = g_build_filename(parent, resolved, NULL);
		g_free(parent);
		g_free(resolved);
		resolved = joined;
	}
	g_free(link_path);

	if (resolved == NULL)
		return;
	if (g_strcmp0(watched_target, resolved) == 0) {
		g_free(resolved);
		return;
	}

	g_clear_object(&target_monitor);
	g_clear_object(&target_dir_monitor);
	g_free(watched_target);
	watched_target = resolved;

	gfile = g_file_new_for_path(watched_target);
	target_monitor = g_file_monitor_file(gfile, G_FILE_MONITOR_WATCH_MOVES, NULL, NULL);
	if (target_monitor != NULL)
		g_signal_connect(target_monitor, "changed", G_CALLBACK(on_target_changed), NULL);
	g_object_unref(gfile);

	dir = g_path_get_dirname(watched_target);
	gfile = g_file_new_for_path(dir);
	target_dir_monitor = g_file_monitor_directory(gfile, G_FILE_MONITOR_WATCH_MOVES, NULL, NULL);
	if (target_dir_monitor != NULL)
		g_signal_connect(target_dir_monitor, "changed", G_CALLBACK(on_config_changed), NULL);
	g_object_unref(gfile);
	g_free(dir);
}

G_MODULE_EXPORT void
gtk_module_init(gint *argc, gchar ***argv)
{
	gchar *dir;
	GFile *gdir;

	(void)argc;
	(void)argv;

	dir = g_build_filename(g_get_user_config_dir(), "gtk-3.0", NULL);
	gdir = g_file_new_for_path(dir);
	config_monitor = g_file_monitor_directory(gdir, G_FILE_MONITOR_WATCH_MOVES, NULL, NULL);
	if (config_monitor != NULL)
		g_signal_connect(config_monitor, "changed", G_CALLBACK(on_config_changed), NULL);
	g_object_unref(gdir);
	g_free(dir);

	rearm_target_monitors();
}
