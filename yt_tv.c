#include <gtk/gtk.h>
#include <webkit2/webkit2.h>
#include <stdio.h>

static void destroy_cb(GtkWidget* widget, gpointer data) {
    gtk_main_quit();
}

static GtkWidget* create_cb(WebKitWebView *webView, WebKitNavigationAction *nav, gpointer data) {
    WebKitURIRequest *req = webkit_navigation_action_get_request(nav);
    const char *uri = webkit_uri_request_get_uri(req);
    if (uri) {
        webkit_web_view_load_uri(webView, uri);
    }
    return NULL;
}

int main(int argc, char* argv[]) {
    gtk_init(&argc, &argv);

    GtkWidget *window = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_default_size(GTK_WINDOW(window), 640, 480);
    gtk_window_fullscreen(GTK_WINDOW(window));
    g_signal_connect(window, "destroy", G_CALLBACK(destroy_cb), NULL);

    WebKitWebsiteDataManager *mgr = webkit_website_data_manager_new(
        "base-data-directory", "/home/ark/.local/share/yt-tv",
        "base-cache-directory", "/home/ark/.cache/yt-tv",
        NULL);
    WebKitWebContext *ctx = webkit_web_context_new_with_website_data_manager(mgr);
    webkit_web_context_set_cache_model(ctx, WEBKIT_CACHE_MODEL_WEB_BROWSER);

    WebKitCookieManager *cm = webkit_website_data_manager_get_cookie_manager(mgr);
    webkit_cookie_manager_set_persistent_storage(cm, "/home/ark/.local/share/yt-tv/cookies.sqlite", WEBKIT_COOKIE_PERSISTENT_STORAGE_SQLITE);

    WebKitUserContentManager *ucm = webkit_user_content_manager_new();
    const char *polyfills =
        "try {"
        "  var exp = Date.now() + 31536000000;"
        "  localStorage.setItem('yt-player-quality', JSON.stringify({data: JSON.stringify({quality: 480, previousQuality: 480}), expiration: exp, creation: Date.now()}));"
        "  if (!Array.prototype.at) { Array.prototype.at = function(n) { n = Math.trunc(n) || 0; if (n < 0) n += this.length; return (n < 0 || n >= this.length) ? undefined : this[n]; }; }"
        "  if (!String.prototype.at) { String.prototype.at = function(n) { n = Math.trunc(n) || 0; if (n < 0) n += this.length; return (n < 0 || n >= this.length) ? undefined : this.charAt(n); }; }"
        "  if (!String.prototype.replaceAll) { String.prototype.replaceAll = function(s, r) { return this.split(s).join(r); }; }"
        "  if (!Object.hasOwn) { Object.hasOwn = function(o, p) { return Object.prototype.hasOwnProperty.call(o, p); }; }"
        "  if (!window.structuredClone) { window.structuredClone = function(v) { return JSON.parse(JSON.stringify(v)); }; }"
        "  if (window.MediaSource && MediaSource.isTypeSupported) {"
        "    var origMSE = MediaSource.isTypeSupported;"
        "    MediaSource.isTypeSupported = function(mime) {"
        "      if (!mime) return false;"
        "      var m = String(mime).toLowerCase();"
        "      if (m.indexOf('vp9') !== -1 || m.indexOf('vp09') !== -1 || m.indexOf('av01') !== -1 || m.indexOf('av1') !== -1 || m.indexOf('webm') !== -1 || m.indexOf('opus') !== -1) return false;"
        "      return origMSE.call(MediaSource, mime);"
        "    };"
        "  }"
        "  var origCPT = HTMLMediaElement.prototype.canPlayType;"
        "  HTMLMediaElement.prototype.canPlayType = function(mime) {"
        "    if (!mime) return '';"
        "    var m = String(mime).toLowerCase();"
        "    if (m.indexOf('vp9') !== -1 || m.indexOf('vp09') !== -1 || m.indexOf('av01') !== -1 || m.indexOf('av1') !== -1 || m.indexOf('webm') !== -1 || m.indexOf('opus') !== -1) return '';"
        "    return origCPT.call(this, mime);"
        "  };"
        "} catch(e) {}";
    WebKitUserScript *script = webkit_user_script_new(polyfills, WEBKIT_USER_CONTENT_INJECT_ALL_FRAMES, WEBKIT_USER_SCRIPT_INJECT_AT_DOCUMENT_START, NULL, NULL);
    webkit_user_content_manager_add_script(ucm, script);

    WebKitUserStyleSheet *noAnim = webkit_user_style_sheet_new(
        "* { transition: none !important; animation: none !important; }",
        WEBKIT_USER_CONTENT_INJECT_ALL_FRAMES,
        WEBKIT_USER_STYLE_LEVEL_USER,
        NULL, NULL);
    webkit_user_content_manager_add_style_sheet(ucm, noAnim);

    WebKitWebView *webView = WEBKIT_WEB_VIEW(g_object_new(WEBKIT_TYPE_WEB_VIEW,
        "web-context", ctx,
        "user-content-manager", ucm,
        NULL));
    g_signal_connect(webView, "create", G_CALLBACK(create_cb), NULL);

    WebKitSettings *settings = webkit_web_view_get_settings(webView);
    webkit_settings_set_user_agent(settings, "Mozilla/5.0 (SmartHub; SMART-TV; U; Linux/SmartTV) AppleWebKit/537.36 (KHTML, like Gecko) SmartTV Safari/537.36");
    webkit_settings_set_enable_webgl(settings, FALSE);
    webkit_settings_set_enable_webaudio(settings, FALSE);
    webkit_settings_set_enable_smooth_scrolling(settings, FALSE);
    webkit_settings_set_enable_page_cache(settings, FALSE);
    webkit_settings_set_enable_mediasource(settings, TRUE);
    webkit_settings_set_enable_dns_prefetching(settings, TRUE);

    gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(webView));
    webkit_web_view_load_uri(webView, "https://www.youtube.com/tv");

    gtk_widget_show_all(window);
    gtk_main();
    return 0;
}
