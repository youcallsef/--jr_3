import 'dart:math' as math;
import 'dart:ui';

const double kTau = math.pi * 2;

double rand2(math.Random r, double a, double b) => a + r.nextDouble() * (b - a);
int randInt(math.Random r, int a, int b) => a + r.nextInt(b - a + 1);
double clampD(double v, double a, double b) => v < a ? a : (v > b ? b : v);
double lerpD(double a, double b, double t) => a + (b - a) * t;

double hypot2(double a, double b) => math.sqrt(a * a + b * b);

double distance(double x1, double y1, double x2, double y2) {
  final dx = x1 - x2;
  final dy = y1 - y2;
  return math.sqrt(dx * dx + dy * dy);
}

/// Anything the world can collide and move: the player and the enemies.
abstract class Movable {
  double get x;
  set x(double value);
  double get y;
  set y(double value);
  double get r;
}

double angDiff(double a, double b) {
  var d = (a - b) % kTau;
  if (d > math.pi) d -= kTau;
  if (d < -math.pi) d += kTau;
  return d;
}

double lerpAngle(double a, double b, double t) => a + angDiff(b, a) * t;

enum GameMode { welcome, playing, paused, gameOver }

enum EnemyKind { grunt, scout, heavy, sniper }

class Player implements Movable {
  Player({required this.x, required this.y});

  @override
  double x;
  @override
  double y;
  @override
  double r = 13;
  double hp = 100;
  double maxHp = 100;
  double aim = -math.pi / 2;
  double fireCd = 0;
  double reloadT = 0;
  double nadeCd = 0;
  double walk = 0;
  double muzzle = 0;
  double hurt = 0;
  double vx = 0;
  double vy = 0;
  double recoil = 0;
  int ammo = 30;
  int mag = 30;

  bool get alive => hp > 0;
  bool get reloading => reloadT > 0;
}

class Enemy implements Movable {
  Enemy({
    required this.kind,
    required this.x,
    required this.y,
    required this.hp,
    required this.spd,
  }) : maxHp = hp,
       aim = 0,
       fireCd = 0.6,
       walk = 0;

  final EnemyKind kind;
  @override
  double x;
  @override
  double y;
  @override
  double r = 12;
  double hp;
  final double maxHp;
  double spd;
  double aim;
  double fireCd;
  double walk;
  double muzzle = 0;
  double hurt = 0;
  double stuck = 0;
  double escapeT = 0;
  double burstT = 0;
  int burstLeft = 0;
  int escapeDir = 1;
  bool los = true;
  bool dying = false;

  bool get alive => hp > 0;

  double get preferredRange => switch (kind) {
    EnemyKind.grunt => 190,
    EnemyKind.scout => 92,
    EnemyKind.heavy => 240,
    EnemyKind.sniper => 430,
  };
}

class Bullet {
  Bullet({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.dmg,
    required this.fromPlayer,
    required this.color,
    required this.width,
    this.life = 1.6,
  });

  double x;
  double y;
  double vx;
  double vy;
  double dmg;
  double life;
  final bool fromPlayer;
  final Color color;
  final double width;
}

class Grenade {
  Grenade({required this.x, required this.y, required this.vx, required this.vy});

  double x;
  double y;
  double vx;
  double vy;
  double fuse = 1.05;
  double spin = 0;
}

class Particle {
  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.color,
    required this.size,
    this.drag = 3,
  }) : max = life;

  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double max;
  final Color color;
  final double size;
  final double drag;
}

class Smoke {
  Smoke({required this.x, required this.y, required this.life, required this.size});

  double x;
  double y;
  double life;
  final double max = 0.9;
  double size;
}

class Pickup {
  Pickup({required this.x, required this.y, required this.kind});

  final double x;
  final double y;
  final PickupKind kind;
  double t = 0;
}

enum PickupKind { health, ammo }

class Decal {
  Decal({required this.x, required this.y, required this.r, required this.color});

  final double x;
  final double y;
  final double r;
  final Color color;
}

class GameBanner {
  GameBanner(this.text, {this.duration = 1.9}) : t = duration;

  final String text;
  double t;
  final double duration;
}

class Shockwave {
  Shockwave({required this.x, required this.y, required this.maxRadius});

  final double x;
  final double y;
  final double maxRadius;
  double t = 0;
  static const double duration = 0.45;
}

/// Floating score / hit text that rises and fades.
class FloatText {
  FloatText({required this.x, required this.y, required this.text, required this.color});

  final double x;
  final double y;
  final String text;
  final Color color;
  double t = 0;
  static const double duration = 0.85;
}
