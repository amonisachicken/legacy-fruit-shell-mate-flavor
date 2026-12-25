/*
 * Fruit Theme Toggle — MATE Panel Applet (out-process factory).
 *
 * Left click: toggle EasySur light/dark (theme, icons, panel, Plank).
 * Right click: open appearance settings menu.
 *
 * Wallpaper deliberately not managed here: always follows current MATE desktop.
 */
#include <mate-panel-applet.h>
#include <gtk/gtk.h>
#include <glib.h>
#include <string.h>

typedef struct {
    MatePanelApplet   *applet;
    GtkWidget         *image;
    GtkWidget         *menu;
    GSettings         *interface_settings;
} FruitThemeToggle;

static gboolean refresh_state (gpointer data);

/* ── helper path resolution ──────────────────────────────────────── */
static gchar *
helper_path (void)
{
    gchar *cfg = g_build_filename (g_get_user_config_dir (),
                                   "fruit-shell", "theme-ctl.path", NULL);
    gchar *path = NULL;

    if (g_file_get_contents (cfg, &path, NULL, NULL)) {
        g_strstrip (path);
        if (*path != '\0' && g_file_test (path, G_FILE_TEST_IS_EXECUTABLE)) {
            g_free (cfg);
            return path;
        }
        g_free (path);
    }
    g_free (cfg);
    return g_build_filename (g_get_home_dir (), ".local/bin",
                             "fruit-theme-ctl", NULL);
}

/* ── run_helper — fork without waiting (setsid avoids being killed when
 *    full apply restarts the panel) ───────────────────────────────── */
static void
run_helper (FruitThemeToggle *self, const gchar *command)
{
    gchar *path = helper_path ();
    GError  *error = NULL;

    if (!g_file_test (path, G_FILE_TEST_IS_EXECUTABLE)) {
        GtkWidget *dialog = gtk_message_dialog_new (NULL, GTK_DIALOG_MODAL,
                GTK_MESSAGE_ERROR, GTK_BUTTONS_CLOSE,
                "找不到主题切换脚本：%s", path);
        gtk_dialog_run (GTK_DIALOG (dialog));
        gtk_widget_destroy (dialog);
        g_free (path);
        return;
    }

    gchar *argv[] = { "/usr/bin/setsid", path, (gchar *) command, NULL };
    g_spawn_async (NULL, argv, NULL, G_SPAWN_SEARCH_PATH, NULL, NULL, NULL, &error);
    g_free (path);

    if (error != NULL) {
        GtkWidget *dialog = gtk_message_dialog_new (NULL, GTK_DIALOG_MODAL,
                GTK_MESSAGE_ERROR, GTK_BUTTONS_CLOSE,
                "无法执行主题切换：%s", error->message);
        gtk_dialog_run (GTK_DIALOG (dialog));
        gtk_widget_destroy (dialog);
        g_error_free (error);
    } else {
        g_timeout_add (700, refresh_state, self);
    }
}

/* ── theme_is_dark — read gsettings directly (no library dependency) ─ */
static gboolean
theme_is_dark (void)
{
    gchar   *out = NULL;
    gint     status = 0;

    if (g_spawn_command_line_sync ("gsettings get org.mate.interface gtk-theme",
                                   &out, NULL, &status, NULL)) {
        if (out != NULL && strstr (out, "Dark") != NULL) {
            g_free (out);
            return TRUE;
        }
        g_free (out);
    }
    return FALSE;
}

/* ── refresh_state — update icon + tooltip based on current mode ──── */
static gboolean
refresh_state (gpointer data)
{
    FruitThemeToggle *self = data;
    gboolean          dark = theme_is_dark ();
    const gchar      *icon = dark ? "weather-clear" : "weather-clear-night";
    gchar           *tooltip;

    if (!gtk_icon_theme_has_icon (gtk_icon_theme_get_default (), icon))
        icon = "preferences-desktop-theme";

    gtk_image_set_from_icon_name (GTK_IMAGE (self->image), icon,
                                  GTK_ICON_SIZE_BUTTON);
    gtk_image_set_pixel_size (GTK_IMAGE (self->image), 16);

    tooltip = g_strdup_printf ("%s\n左键切换浅色/深色，右键打开菜单",
                               dark ? "深色" : "浅色");
    gtk_widget_set_tooltip_text (GTK_WIDGET (self->applet), tooltip);
    g_free (tooltip);

    return G_SOURCE_REMOVE;
}

/* ── callbacks ───────────────────────────────────────────────────── */
static void
on_menu_show (GtkWidget *widget, gpointer data)
{
    refresh_state (data);
}

/* 外部切换主题（脚本、外观设置）时也同步图标与提示。 */
static void
on_theme_changed (GSettings *settings, const gchar *key, gpointer data)
{
    refresh_state (data);
}

static void
on_open_appearance (GtkMenuItem *item, gpointer data)
{
    g_spawn_command_line_async ("mate-appearance-properties", NULL);
}

static gboolean
on_button_press (MatePanelApplet *applet,
                 GdkEventButton *event,
                 gpointer user_data)
{
    FruitThemeToggle *self = user_data;

    if (event->button == 3) {
        /* Right-click: popup menu */
        refresh_state (self);
        gtk_widget_show_all (self->menu);
        gtk_menu_popup_at_pointer (GTK_MENU (self->menu),
                                   (GdkEvent *) event);
        return TRUE;
    }
    if (event->button == 1) {
        /* Left-click: toggle theme */
        run_helper (self, "toggle");
        return TRUE;
    }
    return FALSE;
}

static GtkWidget *
build_menu (FruitThemeToggle *self)
{
    GtkWidget *appearance;

    GtkWidget *menu = gtk_menu_new ();

    appearance = gtk_menu_item_new_with_label ("打开外观设置…");
    g_signal_connect (appearance, "activate",
                      G_CALLBACK (on_open_appearance), self);
    gtk_menu_shell_append (GTK_MENU_SHELL (menu), appearance);

    gtk_widget_show_all (menu);
    return menu;
}

static void
on_free_data (MatePanelApplet *plugin, gpointer data)
{
    FruitThemeToggle *self = data;
    if (self->menu != NULL)
        gtk_widget_destroy (self->menu);
    if (self->interface_settings != NULL)
        g_object_unref (self->interface_settings);
    g_free (self);
}

/* ── factory callback — invoked when mate-panel creates our applet ─ */
static gboolean
factory_cb (MatePanelApplet *applet,
            const gchar     *iid,
            gpointer         user_data)
{
    FruitThemeToggle *self = g_slice_new0 (FruitThemeToggle);

    self->applet = applet;

    /* MatePanelApplet inherits GtkEventBox — add child widget directly. */
    self->image = gtk_image_new_from_icon_name ("weather-clear-night",
                                                GTK_ICON_SIZE_BUTTON);
    gtk_image_set_pixel_size (GTK_IMAGE (self->image), 16);

    gtk_container_add (GTK_CONTAINER (applet), self->image);
    gtk_widget_set_size_request (GTK_WIDGET (applet), 24, 24);

    g_signal_connect (applet, "button-press-event",
                      G_CALLBACK (on_button_press), self);
    gtk_widget_set_tooltip_text (GTK_WIDGET (applet),
                                 "左键切换浅色/深色，右键打开菜单");

    self->menu = build_menu (self);

    g_signal_connect (self->menu, "show",
                      G_CALLBACK (on_menu_show), self);
    g_signal_connect (applet, "free-data",
                      G_CALLBACK (on_free_data), self);

    /* React to theme changes made outside this applet (scripts, settings UI). */
    self->interface_settings = g_settings_new ("org.mate.interface");
    g_signal_connect (self->interface_settings, "changed::gtk-theme",
                      G_CALLBACK (on_theme_changed), self);

    refresh_state (self);

    /* out-process applet: the panel only shows the frame, children must be
       explicitly shown or the icon stays invisible. */
    gtk_widget_show_all (GTK_WIDGET (applet));

    return TRUE;
}

MATE_PANEL_APPLET_OUT_PROCESS_FACTORY (
    "FruitThemeToggleAppletFactory",
    PANEL_TYPE_APPLET,    /* Use proper GType, not NULL */
    "Fruit 主题切换",
    factory_cb,
    NULL)
