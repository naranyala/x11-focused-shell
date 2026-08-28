#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <xcb/xcb.h>
#include <xcb/xcb_ewmh.h>
#include <xcb/xcb_icccm.h>

static void print_json_string(const char *value, size_t length) {
    putchar('"');
    for (size_t i = 0; i < length; ++i) {
        const unsigned char character = (unsigned char)value[i];
        switch (character) {
        case '"': fputs("\\\"", stdout); break;
        case '\\': fputs("\\\\", stdout); break;
        case '\b': fputs("\\b", stdout); break;
        case '\f': fputs("\\f", stdout); break;
        case '\n': fputs("\\n", stdout); break;
        case '\r': fputs("\\r", stdout); break;
        case '\t': fputs("\\t", stdout); break;
        default:
            if (character < 0x20) {
                printf("\\u%04x", character);
            } else {
                putchar(character);
            }
        }
    }
    putchar('"');
}

static bool property_has_atom(xcb_connection_t *connection,
                              xcb_window_t window,
                              xcb_atom_t property,
                              xcb_atom_t wanted) {
    xcb_get_property_cookie_t cookie = xcb_get_property(
        connection, 0, window, property, XCB_ATOM_ATOM, 0, UINT32_MAX);
    xcb_get_property_reply_t *reply = xcb_get_property_reply(connection, cookie, NULL);
    if (reply == NULL || reply->format != 32) {
        free(reply);
        return false;
    }

    const size_t count = (size_t)xcb_get_property_value_length(reply) / sizeof(xcb_atom_t);
    const xcb_atom_t *atoms = (const xcb_atom_t *)xcb_get_property_value(reply);
    bool found = false;
    for (size_t i = 0; i < count; ++i) {
        if (atoms[i] == wanted) {
            found = true;
            break;
        }
    }
    free(reply);
    return found;
}

static uint32_t window_desktop(xcb_connection_t *connection,
                               xcb_window_t window,
                               xcb_atom_t property) {
    xcb_get_property_cookie_t cookie = xcb_get_property(
        connection, 0, window, property, XCB_ATOM_CARDINAL, 0, 1);
    xcb_get_property_reply_t *reply = xcb_get_property_reply(connection, cookie, NULL);
    if (reply == NULL || reply->format != 32 || xcb_get_property_value_length(reply) < 4) {
        free(reply);
        return UINT32_MAX;
    }
    const uint32_t desktop = *(const uint32_t *)xcb_get_property_value(reply);
    free(reply);
    return desktop;
}

static void print_window(xcb_connection_t *connection,
                         xcb_ewmh_connection_t *ewmh,
                         xcb_window_t window) {
    xcb_icccm_get_wm_class_reply_t class_reply = {0};
    const bool has_class = xcb_icccm_get_wm_class_reply(
        connection, xcb_icccm_get_wm_class(connection, window), &class_reply, NULL);
    if (!has_class || class_reply.class_name == NULL) {
        xcb_icccm_get_wm_class_reply_wipe(&class_reply);
        return;
    }

    xcb_ewmh_get_utf8_strings_reply_t title_reply = {0};
    const bool has_ewmh_title = xcb_ewmh_get_wm_name_reply(
        ewmh, xcb_ewmh_get_wm_name(ewmh, window), &title_reply, NULL);
    xcb_icccm_get_text_property_reply_t legacy_title = {0};
    const bool has_legacy_title = (!has_ewmh_title || title_reply.strings == NULL) &&
        xcb_icccm_get_wm_name_reply(
            connection, xcb_icccm_get_wm_name(connection, window), &legacy_title, NULL);
    if (!has_ewmh_title || title_reply.strings == NULL) {
        xcb_ewmh_get_utf8_strings_reply_wipe(&title_reply);
    }

    const bool hidden = property_has_atom(connection, window, ewmh->_NET_WM_STATE,
                                          ewmh->_NET_WM_STATE_HIDDEN);
    const bool urgent = property_has_atom(connection, window, ewmh->_NET_WM_STATE,
                                          ewmh->_NET_WM_STATE_DEMANDS_ATTENTION);
    const uint32_t desktop = window_desktop(connection, window, ewmh->_NET_WM_DESKTOP);

    char id[sizeof("0x00000000")];
    snprintf(id, sizeof(id), "0x%08" PRIx32, (uint32_t)window);
    printf("{\"type\":\"window\",\"id\":");
    print_json_string(id, strlen(id));
    printf(",\"class\":");
    print_json_string(class_reply.class_name, strlen(class_reply.class_name));
    printf(",\"title\":");
    if (has_ewmh_title && title_reply.strings != NULL) {
        print_json_string(title_reply.strings, title_reply.strings_len);
    } else if (has_legacy_title && legacy_title.name != NULL) {
        print_json_string(legacy_title.name, legacy_title.name_len);
    } else {
        print_json_string(class_reply.class_name, strlen(class_reply.class_name));
    }
    printf(",\"desktop\":");
    if (desktop == UINT32_MAX) printf("null"); else printf("%" PRIu32, desktop);
    printf(",\"hidden\":%s,\"urgent\":%s}\n", hidden ? "true" : "false",
           urgent ? "true" : "false");

    if (has_ewmh_title && title_reply.strings != NULL) {
        xcb_ewmh_get_utf8_strings_reply_wipe(&title_reply);
    }
    if (has_legacy_title && legacy_title.name != NULL) {
        xcb_icccm_get_text_property_reply_wipe(&legacy_title);
    }
    xcb_icccm_get_wm_class_reply_wipe(&class_reply);
}

static int snapshot(xcb_connection_t *connection,
                    xcb_ewmh_connection_t *ewmh,
                    int screen_number) {
    xcb_window_t active = XCB_WINDOW_NONE;
    xcb_ewmh_get_active_window_reply(
        ewmh, xcb_ewmh_get_active_window(ewmh, screen_number), &active, NULL);

    char active_id[sizeof("0x00000000")];
    snprintf(active_id, sizeof(active_id), "0x%08" PRIx32, (uint32_t)active);
    printf("{\"type\":\"active\",\"id\":");
    print_json_string(active_id, strlen(active_id));
    printf("}\n");

    xcb_ewmh_get_windows_reply_t clients = {0};
    if (!xcb_ewmh_get_client_list_reply(
            ewmh, xcb_ewmh_get_client_list(ewmh, screen_number), &clients, NULL)) {
        fflush(stdout);
        return 0;
    }

    for (uint32_t i = 0; i < clients.windows_len; ++i) {
        const xcb_window_t window = clients.windows[i];
        if (property_has_atom(connection, window, ewmh->_NET_WM_WINDOW_TYPE,
                              ewmh->_NET_WM_WINDOW_TYPE_DESKTOP) ||
            property_has_atom(connection, window, ewmh->_NET_WM_WINDOW_TYPE,
                              ewmh->_NET_WM_WINDOW_TYPE_DOCK) ||
            property_has_atom(connection, window, ewmh->_NET_WM_WINDOW_TYPE,
                              ewmh->_NET_WM_WINDOW_TYPE_NOTIFICATION) ||
            property_has_atom(connection, window, ewmh->_NET_WM_WINDOW_TYPE,
                              ewmh->_NET_WM_WINDOW_TYPE_TOOLTIP) ||
            property_has_atom(connection, window, ewmh->_NET_WM_WINDOW_TYPE,
                              ewmh->_NET_WM_WINDOW_TYPE_MENU) ||
            property_has_atom(connection, window, ewmh->_NET_WM_WINDOW_TYPE,
                              ewmh->_NET_WM_WINDOW_TYPE_SPLASH) ||
            property_has_atom(connection, window, ewmh->_NET_WM_STATE,
                              ewmh->_NET_WM_STATE_SKIP_TASKBAR)) {
            continue;
        }
        print_window(connection, ewmh, window);
    }
    xcb_ewmh_get_windows_reply_wipe(&clients);
    fflush(stdout);
    return 0;
}

static bool parse_window_id(const char *text, xcb_window_t *window) {
    if (text == NULL || *text == '\0') return false;
    char *end = NULL;
    const unsigned long value = strtoul(text, &end, 0);
    if (*end != '\0' || value > UINT32_MAX) return false;
    *window = (xcb_window_t)value;
    return true;
}

static int send_window_message(xcb_connection_t *connection,
                               xcb_ewmh_connection_t *ewmh,
                               int screen_number,
                               xcb_window_t window,
                               xcb_atom_t type) {
    xcb_client_message_event_t event = {0};
    event.response_type = XCB_CLIENT_MESSAGE;
    event.window = window;
    event.type = type;
    event.format = 32;
    event.data.data32[0] = 1;
    event.data.data32[1] = XCB_CURRENT_TIME;
    xcb_send_event(connection, false, ewmh->screens[screen_number]->root,
                   XCB_EVENT_MASK_SUBSTRUCTURE_REDIRECT | XCB_EVENT_MASK_SUBSTRUCTURE_NOTIFY,
                   (const char *)&event);
    xcb_flush(connection);
    return xcb_connection_has_error(connection) ? 1 : 0;
}

static void usage(const char *program) {
    printf("Usage: %s snapshot | activate WINDOW_ID | close WINDOW_ID\n", program);
}

int main(int argc, char **argv) {
    if (argc < 2 || strcmp(argv[1], "--help") == 0 || strcmp(argv[1], "-h") == 0) {
        usage(argv[0]);
        return argc < 2 ? 2 : 0;
    }

    int screen_number = 0;
    xcb_connection_t *connection = xcb_connect(NULL, &screen_number);
    if (connection == NULL || xcb_connection_has_error(connection)) {
        fputs("x11-focused-bridge: unable to connect to the X11 display\n", stderr);
        if (connection != NULL) xcb_disconnect(connection);
        return 1;
    }

    xcb_ewmh_connection_t ewmh = {0};
    xcb_intern_atom_cookie_t *atom_cookies = xcb_ewmh_init_atoms(connection, &ewmh);
    if (atom_cookies == NULL || !xcb_ewmh_init_atoms_replies(&ewmh, atom_cookies, NULL)) {
        fputs("x11-focused-bridge: unable to initialize EWMH atoms\n", stderr);
        free(atom_cookies);
        xcb_disconnect(connection);
        return 1;
    }

    int result = 0;
    if (strcmp(argv[1], "snapshot") == 0 && argc == 2) {
        result = snapshot(connection, &ewmh, screen_number);
    } else if ((strcmp(argv[1], "activate") == 0 || strcmp(argv[1], "close") == 0) && argc == 3) {
        xcb_window_t window = XCB_WINDOW_NONE;
        if (!parse_window_id(argv[2], &window)) {
            fprintf(stderr, "x11-focused-bridge: invalid window id: %s\n", argv[2]);
            result = 2;
        } else {
            result = send_window_message(connection, &ewmh, screen_number, window,
                                         strcmp(argv[1], "activate") == 0
                                             ? ewmh._NET_ACTIVE_WINDOW
                                             : ewmh._NET_CLOSE_WINDOW);
        }
    } else {
        usage(argv[0]);
        result = 2;
    }

    xcb_ewmh_connection_wipe(&ewmh);
    xcb_disconnect(connection);
    return result;
}
