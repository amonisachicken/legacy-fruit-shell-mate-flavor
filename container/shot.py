import gi, sys, os
gi.require_version('Gdk', '3.0')
from gi.repository import Gdk
d = Gdk.Display.get_default()
if d is None:
    sys.exit('ERROR: no display')
s = d.get_default_screen()
w, h = s.get_width(), s.get_height()
pb = Gdk.pixbuf_get_from_window(s.get_root_window(), 0, 0, w, h)
if pb is None:
    sys.exit('ERROR: null pixbuf')
pb.savev(sys.argv[1], 'png', [], [])
print(f'saved {sys.argv[1]} {w}x{h}')
