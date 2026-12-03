"""Save the kitty session and color the tabs by folder, as on the host laptop.

Every 10 seconds, save the open windows, tabs, splits and folders to
last.kitty-session, which kitty.conf loads at start. Color each tab title by
the folder of its active window. Edit COLORS to add folders. The first prefix
that matches wins.
"""
import os

from kitty.config import atomic_save
from kitty.fast_data_types import add_timer
from kitty.session import default_save_as_session_opts
from kitty.window import Window

HOME = os.path.expanduser('~')
SESSION = os.path.join(HOME, '.config/kitty/last.kitty-session')
SAVE_INTERVAL_S = 10.0
COLOR_INTERVAL_S = 2.0
COLORS = [
    (f'{HOME}/nixos-config', 0xf28b82),
    (f'{HOME}/Coding/godot-game', 0x8bd5a0),
]

_state = {'last': None}


def color_for(cwd):
    for prefix, color in COLORS:
        if cwd == prefix or cwd.startswith(prefix + os.sep):
            return color
    return None


def oldest_cwd(window):
    # kitty takes the newest process of the foreground group, which can be a helper
    # such as wl-copy that Claude Code leaves running in /. The oldest is the program itself.
    return window.get_cwd_of_child(oldest=True) or ''


def save(boss):
    newest = Window.get_cwd_of_child
    Window.get_cwd_of_child = lambda self, oldest=False: newest(self, oldest=True)
    try:
        session = '\n'.join(boss.serialize_state_as_session(SESSION, default_save_as_session_opts()))
    finally:
        Window.get_cwd_of_child = newest
    # Skip an empty session, so a closing kitty never wipes the last one.
    if 'launch' in session and session != _state['last']:
        atomic_save(session.encode(), SESSION)
        _state['last'] = session


def paint(boss):
    for tab in boss.all_tabs:
        window = tab.active_window
        color = color_for(oldest_cwd(window) if window else '')
        if tab.active_fg != color or tab.inactive_fg != color:
            tab.active_fg = tab.inactive_fg = color
            tab.mark_tab_bar_dirty()


def on_load(boss, data):
    add_timer(lambda _: save(boss), SAVE_INTERVAL_S, True)
    add_timer(lambda _: paint(boss), COLOR_INTERVAL_S, True)
