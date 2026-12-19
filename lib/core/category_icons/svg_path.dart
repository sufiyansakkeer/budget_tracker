import 'dart:ui';

/// Reads SVG path data (`d`) into a [Path]: M L H V C S Q T A Z, absolute
/// and relative. Enough for the category icons, which are drawn in it; not
/// a general SVG reader.
Path parseSvgPath(String d) {
  final path = Path();
  final t = _Tokens(d);
  var cx = 0.0, cy = 0.0; // current point
  var sx = 0.0, sy = 0.0; // subpath start
  double? qx, qy; // last quadratic control point
  double? kx, ky; // last cubic control point
  String? cmd;
  while (t.more) {
    final c = t.command();
    if (c != null) {
      cmd = c;
    } else if (cmd == null) {
      throw FormatException('Path data starts without a command', d);
    }
    final rel = cmd.toLowerCase() == cmd;
    final ox = rel ? cx : 0.0, oy = rel ? cy : 0.0;
    switch (cmd.toUpperCase()) {
      case 'M':
        cx = ox + t.number();
        cy = oy + t.number();
        path.moveTo(cx, cy);
        sx = cx;
        sy = cy;
        // Pairs after the first are line-tos.
        cmd = rel ? 'l' : 'L';
        qx = qy = kx = ky = null;
      case 'L':
        cx = ox + t.number();
        cy = oy + t.number();
        path.lineTo(cx, cy);
        qx = qy = kx = ky = null;
      case 'H':
        cx = ox + t.number();
        path.lineTo(cx, cy);
        qx = qy = kx = ky = null;
      case 'V':
        cy = oy + t.number();
        path.lineTo(cx, cy);
        qx = qy = kx = ky = null;
      case 'C':
        final x1 = ox + t.number(), y1 = oy + t.number();
        final x2 = ox + t.number(), y2 = oy + t.number();
        cx = ox + t.number();
        cy = oy + t.number();
        path.cubicTo(x1, y1, x2, y2, cx, cy);
        kx = x2;
        ky = y2;
        qx = qy = null;
      case 'S':
        final x1 = kx == null ? cx : 2 * cx - kx;
        final y1 = ky == null ? cy : 2 * cy - ky;
        final x2 = ox + t.number(), y2 = oy + t.number();
        cx = ox + t.number();
        cy = oy + t.number();
        path.cubicTo(x1, y1, x2, y2, cx, cy);
        kx = x2;
        ky = y2;
        qx = qy = null;
      case 'Q':
        final x1 = ox + t.number(), y1 = oy + t.number();
        cx = ox + t.number();
        cy = oy + t.number();
        path.quadraticBezierTo(x1, y1, cx, cy);
        qx = x1;
        qy = y1;
        kx = ky = null;
      case 'T':
        final x1 = qx == null ? cx : 2 * cx - qx;
        final y1 = qy == null ? cy : 2 * cy - qy;
        cx = ox + t.number();
        cy = oy + t.number();
        path.quadraticBezierTo(x1, y1, cx, cy);
        qx = x1;
        qy = y1;
        kx = ky = null;
      case 'A':
        final rx = t.number(), ry = t.number(), rot = t.number();
        final large = t.flag(), sweep = t.flag();
        cx = ox + t.number();
        cy = oy + t.number();
        path.arcToPoint(
          Offset(cx, cy),
          radius: Radius.elliptical(rx.abs(), ry.abs()),
          rotation: rot,
          largeArc: large,
          // SVG's sweep 1 is the positive angle, clockwise on screen.
          clockwise: sweep,
        );
        qx = qy = kx = ky = null;
      case 'Z':
        path.close();
        cx = sx;
        cy = sy;
        qx = qy = kx = ky = null;
        // Z takes no numbers: the next token must be a command.
        cmd = null;
      default:
        throw FormatException('Unknown path command $cmd', d);
    }
  }
  return path;
}

class _Tokens {
  final String s;
  int i = 0;
  _Tokens(this.s);

  static const _commands = 'MmLlHhVvCcSsQqTtAaZz';

  void _skip() {
    while (i < s.length) {
      final c = s.codeUnitAt(i);
      // space, tab, CR, LF, comma
      if (c == 0x20 || c == 0x09 || c == 0x0D || c == 0x0A || c == 0x2C) {
        i++;
      } else {
        break;
      }
    }
  }

  bool get more {
    _skip();
    return i < s.length;
  }

  /// The command at the cursor, consumed; null when a number is next.
  String? command() {
    _skip();
    final c = s[i];
    if (_commands.contains(c)) {
      i++;
      return c;
    }
    return null;
  }

  /// An arc flag: one digit, which may touch the next number ("01-2").
  bool flag() {
    _skip();
    final c = s[i++];
    if (c != '0' && c != '1') throw FormatException('Bad arc flag', s, i);
    return c == '1';
  }

  double number() {
    _skip();
    final start = i;
    if (i < s.length && (s[i] == '-' || s[i] == '+')) i++;
    var dot = false;
    while (i < s.length) {
      final c = s[i];
      if (c == '.') {
        // A second dot starts the next number (".5.5").
        if (dot) break;
        dot = true;
        i++;
      } else if (c.codeUnitAt(0) >= 0x30 && c.codeUnitAt(0) <= 0x39) {
        i++;
      } else if ((c == 'e' || c == 'E') && i > start) {
        i++;
        if (i < s.length && (s[i] == '-' || s[i] == '+')) i++;
      } else {
        break;
      }
    }
    if (i == start) throw FormatException('Expected a number', s, i);
    return double.parse(s.substring(start, i));
  }
}
