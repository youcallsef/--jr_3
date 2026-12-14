import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'world.dart';

/// Pure-Dart simulation for the game. The widget layer only reads state and
/// feeds input, so the whole game can be stepped from tests.
class GameEngine extends ChangeNotifier {
  GameEngine({int seed = 7}) : _seed = seed {
    world = CityWorld.generate(seed: seed);
    _resetState();
  }

  final int _seed;
  late CityWorld world;

  GameMode mode = GameMode.welcome;
  late Player player;
  final List<Enemy> enemies = <Enemy>[];
  final List<Bullet> bullets = <Bullet>[];
  final List<Grenade> grenades = <Grenade>[];
  final List<Particle> particles = <Particle>[];
  final List<Smoke> smoke = <Smoke>[];
  final List<Pickup> pickups = <Pickup>[];
  final List<Decal> decals = <Decal>[];
  final List<GameBanner> banners = <GameBanner>[];
  final List<Shockwave> shockwaves = <Shockwave>[];
  final List<FloatText> floaters = <FloatText>[];

  int score = 0;
  int wave = 0;
  int kills = 0;
  int spawnLeft = 0;
  double spawnTimer = 0;
  double betweenTimer = 1.4;
  double shake = 0;
  double flash = 0;
  double hint = 0;
  double time = 0;
  double camX = CityWorld.size / 2;
  double camY = CityWorld.size / 2;
  double zoom = 0.78;

  // Input.
  double stickX = 0;
  double stickY = 0;
  bool stickActive = false;
  bool firing = false;
  bool _nadeQueued = false;
  bool _reloadQueued = false;

  static const double playerSpeed = 214;
  static const double aimRange = 560;
  static const double grenadeCooldown = 7;

  void _resetState() {
    player = Player(x: world.spawn.dx, y: world.spawn.dy);
    enemies.clear();
    bullets.clear();
    grenades.clear();
    particles.clear();
    smoke.clear();
    pickups.clear();
    decals.clear();
    banners.clear();
    shockwaves.clear();
    floaters.clear();
    score = 0;
    wave = 0;
    kills = 0;
    spawnLeft = 0;
    spawnTimer = 0;
    betweenTimer = 1.4;
    shake = 0;
    flash = 0;
    hint = 0;
    time = 0;
    stickX = 0;
    stickY = 0;
    stickActive = false;
    firing = false;
    _nadeQueued = false;
    _reloadQueued = false;
    camX = player.x;
    camY = player.y;
  }

  /// Builds a fresh city and drops the player into it.
  void startGame() {
    world = CityWorld.generate(seed: _seed);
    _resetState();
    mode = GameMode.playing;
    hint = 5.5;
    banners.add(GameBanner('يلا بينا', duration: 1.6));
    notifyListeners();
  }

  void restart() => startGame();

  void pause() {
    if (mode != GameMode.playing) return;
    mode = GameMode.paused;
    stickX = 0;
    stickY = 0;
    stickActive = false;
    firing = false;
    notifyListeners();
  }

  /// Back to the basics screen (used by the pause and game-over cards).
  void showWelcome() {
    mode = GameMode.welcome;
    stickX = 0;
    stickY = 0;
    stickActive = false;
    firing = false;
    notifyListeners();
  }

  void resume() {
    if (mode != GameMode.paused) return;
    mode = GameMode.playing;
    notifyListeners();
  }

  void setStick(double x, double y, {bool active = true}) {
    stickX = x;
    stickY = y;
    stickActive = active;
    if (!active) {
      stickX = 0;
      stickY = 0;
    }
  }

  void setFiring(bool value) => firing = value;

  void requestReload() => _reloadQueued = true;

  void requestGrenade() => _nadeQueued = true;

  // ---------------------------------------------------------------- update

  void update(double dt) {
    if (mode == GameMode.paused) return;
    if (mode != GameMode.playing) {
      // Keep the world breathing on the game-over screen.
      _updateParticles(dt);
      shake = math.max(0, shake - dt * 34);
      flash = math.max(0, flash - dt * 1.6);
      _updateBanners(dt);
      notifyListeners();
      return;
    }
    time += dt;
    _updatePlayer(dt);
    _updateEnemies(dt);
    _updateBullets(dt);
    _updateGrenades(dt);
    _updateParticles(dt);
    _updatePickups(dt);
    _updateWaves(dt);
    _updateBanners(dt);

    shake = math.max(0, shake - dt * 34);
    flash = math.max(0, flash - dt * 1.6);
    hint = math.max(0, hint - dt);

    final k = 1 - math.exp(-dt * 8);
    camX += (player.x - camX) * k;
    camY += (player.y - camY) * k;
    notifyListeners();
  }

  void _updateBanners(double dt) {
    for (var i = banners.length - 1; i >= 0; i--) {
      banners[i].t -= dt;
      if (banners[i].t <= 0) banners.removeAt(i);
    }
    for (var i = floaters.length - 1; i >= 0; i--) {
      floaters[i].t += dt;
      if (floaters[i].t >= FloatText.duration) floaters.removeAt(i);
    }
    for (var i = shockwaves.length - 1; i >= 0; i--) {
      shockwaves[i].t += dt;
      if (shockwaves[i].t >= Shockwave.duration) shockwaves.removeAt(i);
    }
  }

  void _moveEntity(Movable e, double vx, double vy, double dt) {
    if (vx != 0) {
      final nx = e.x + vx * dt;
      if (!world.blocked(nx, e.y, e.r)) e.x = nx;
    }
    if (vy != 0) {
      final ny = e.y + vy * dt;
      if (!world.blocked(e.x, ny, e.r)) e.y = ny;
    }
    e.x = clampD(e.x, e.r + 2, CityWorld.size - e.r - 2);
    e.y = clampD(e.y, e.r + 2, CityWorld.size - e.r - 2);
  }

  Enemy? _nearestEnemy(double maxD) {
    Enemy? best;
    Enemy? fallback;
    var bd = maxD;
    var bfd = maxD;
    for (final e in enemies) {
      if (!e.alive) continue;
      final d = hypot2(e.x - player.x, e.y - player.y);
      if (d >= maxD) continue;
      if (d < bfd) {
        bfd = d;
        fallback = e;
      }
      if (d < bd && e.los) {
        bd = d;
        best = e;
      }
    }
    return best ?? fallback;
  }

  void _updatePlayer(double dt) {
    var mx = 0.0;
    var my = 0.0;
    if (stickActive) {
      mx = stickX;
      my = stickY;
      final len = math.sqrt(mx * mx + my * my);
      if (len > 1) {
        mx /= len;
        my /= len;
      }
    }
    final mag = math.sqrt(mx * mx + my * my);
    final px0 = player.x;
    final py0 = player.y;
    _moveEntity(player, mx * playerSpeed, my * playerSpeed, dt);
    if (dt > 0) {
      player.vx = (player.x - px0) / dt;
      player.vy = (player.y - py0) / dt;
    }
    if (mag > 0.06) player.walk += dt * 11;

    final target = _nearestEnemy(aimRange);
    final firingNow = firing;
    if (target != null && (firingNow || mag <= 0.06)) {
      final want = math.atan2(target.y - player.y, target.x - player.x);
      player.aim = lerpAngle(player.aim, want, math.min(1, dt * (firingNow ? 22 : 10)));
    } else if (mag > 0.06) {
      player.aim = lerpAngle(player.aim, math.atan2(my, mx), math.min(1, dt * 14));
    }

    player.fireCd -= dt;
    player.muzzle = math.max(0, player.muzzle - dt);
    player.hurt = math.max(0, player.hurt - dt);
    player.recoil = math.max(0, player.recoil - dt * 4);
    if (player.reloadT > 0) {
      player.reloadT -= dt;
      if (player.reloadT <= 0) player.ammo = player.mag;
    }
    if (_reloadQueued) {
      _reloadQueued = false;
      _startReload();
    }
    if (firing) {
      if (player.fireCd <= 0 && player.reloadT <= 0) {
        if (player.ammo > 0) {
          _shootPlayer();
        } else {
          _startReload();
        }
      }
    }
    player.nadeCd = math.max(0, player.nadeCd - dt);
    if (_nadeQueued) {
      _nadeQueued = false;
      _throwGrenade();
    }
  }

  void _startReload() {
    if (player.reloadT > 0 || player.ammo >= player.mag) return;
    player.reloadT = 1.0;
  }

  void _shootPlayer() {
    player.ammo--;
    player.fireCd = 0.105;
    player.muzzle = 0.055;
    player.recoil = 1;
    final a = player.aim + (math.Random().nextDouble() - 0.5) * 0.056;
    final sx = player.x + math.cos(a) * 24;
    final sy = player.y + math.sin(a) * 24;
    bullets.add(
      Bullet(
        x: sx,
        y: sy,
        vx: math.cos(a) * 1080,
        vy: math.sin(a) * 1080,
        dmg: 26,
        fromPlayer: true,
        color: const Color(0xFFFFE39A),
        width: 3.1,
        life: 1.1,
      ),
    );
    for (var i = 0; i < 3; i++) {
      final ang = a + (math.Random().nextDouble() - 0.5) * 1.2;
      final sp = 70 + math.Random().nextDouble() * 120;
      particles.add(
        Particle(
          x: sx,
          y: sy,
          vx: math.cos(ang) * sp,
          vy: math.sin(ang) * sp,
          life: 0.12,
          color: const Color(0xFFFFD36B),
          size: 2.4,
        ),
      );
    }
    smoke.add(Smoke(x: sx, y: sy, life: 0.45, size: 7));
    shake = math.max(shake, 1.8);
    if (player.ammo <= 0) _startReload();
  }

  void _throwGrenade() {
    if (player.nadeCd > 0) return;
    player.nadeCd = grenadeCooldown;
    final a = player.aim;
    grenades.add(
      Grenade(
        x: player.x + math.cos(a) * 18,
        y: player.y + math.sin(a) * 18,
        vx: math.cos(a) * 560,
        vy: math.sin(a) * 560,
      ),
    );
  }

  void _explode(double x, double y) {
    const radius = 150.0;
    for (final e in enemies) {
      if (!e.alive) continue;
      final d = hypot2(e.x - x, e.y - y);
      if (d < radius + e.r) {
        _hurtEnemy(e, 96 * (1 - d / (radius + e.r)) + 12);
      }
    }
    final pd = hypot2(player.x - x, player.y - y);
    if (pd < radius) _hurtPlayer(46 * (1 - pd / radius));
    for (var k = 0; k < 36; k++) {
      final ang = math.Random().nextDouble() * kTau;
      final sp = 60 + math.Random().nextDouble() * 380;
      particles.add(
        Particle(
          x: x,
          y: y,
          vx: math.cos(ang) * sp,
          vy: math.sin(ang) * sp,
          life: 0.25 + math.Random().nextDouble() * 0.4,
          color: math.Random().nextBool() ? const Color(0xFFFFB347) : const Color(0xFFFFE9A8),
          size: 2 + math.Random().nextDouble() * 3.4,
        ),
      );
    }
    for (var k = 0; k < 6; k++) {
      smoke.add(
        Smoke(
          x: x + (math.Random().nextDouble() - 0.5) * 40,
          y: y + (math.Random().nextDouble() - 0.5) * 40,
          life: 0.9,
          size: 16 + math.Random().nextDouble() * 18,
        ),
      );
    }
    decals.add(Decal(x: x, y: y, r: radius * 0.5, color: const Color(0x8C14100E)));
    if (decals.length > 70) decals.removeAt(0);
    shockwaves.add(Shockwave(x: x, y: y, maxRadius: radius));
    shake = math.max(shake, 13);
  }

  void _hurtEnemy(Enemy e, double dmg) {
    e.hp -= dmg;
    e.hurt = 0.14;
    for (var i = 0; i < 5; i++) {
      particles.add(
        Particle(
          x: e.x,
          y: e.y,
          vx: (math.Random().nextDouble() - 0.5) * 180,
          vy: (math.Random().nextDouble() - 0.5) * 180,
          life: 0.2 + math.Random().nextDouble() * 0.25,
          color: const Color(0xFFC0392B),
          size: 1.6 + math.Random().nextDouble() * 1.8,
        ),
      );
    }
    if (e.hp <= 0 && !e.dying) {
      e.dying = true;
      kills++;
      score += _scoreFor(e.kind);
      decals.add(
        Decal(
          x: e.x,
          y: e.y,
          r: 11 + math.Random().nextDouble() * 7,
          color: const Color(0x61701612),
        ),
      );
      if (decals.length > 70) decals.removeAt(0);
      floaters.add(
        FloatText(x: e.x, y: e.y - 16, text: '+${_scoreFor(e.kind)}', color: const Color(0xFFFFD36B)),
      );
      final roll = math.Random().nextDouble();
      if (roll < 0.22) {
        pickups.add(Pickup(x: e.x, y: e.y, kind: PickupKind.health));
      } else if (roll < 0.40) {
        pickups.add(Pickup(x: e.x, y: e.y, kind: PickupKind.ammo));
      }
    }
  }

  int _scoreFor(EnemyKind kind) => switch (kind) {
    EnemyKind.grunt => 100,
    EnemyKind.scout => 80,
    EnemyKind.heavy => 180,
    EnemyKind.sniper => 220,
  };

  void _hurtPlayer(double dmg) {
    if (mode != GameMode.playing) return;
    player.hp -= dmg;
    player.hurt = 0.2;
    shake = math.max(shake, 5.5);
    flash = math.min(0.5, flash + 0.3);
    if (player.hp <= 0) {
      player.hp = 0;
      mode = GameMode.gameOver;
      firing = false;
      stickActive = false;
      stickX = 0;
      stickY = 0;
      notifyListeners();
    }
  }

  void _updateEnemies(double dt) {
    for (var i = 0; i < enemies.length; i++) {
      final e = enemies[i];
      if (!e.alive) continue;
      e.muzzle = math.max(0, e.muzzle - dt);
      e.hurt = math.max(0, e.hurt - dt);
      final dx = player.x - e.x;
      final dy = player.y - e.y;
      final d = math.max(0.001, math.sqrt(dx * dx + dy * dy));
      final los = world.hasLineOfSight(e.x, e.y, player.x, player.y);
      e.los = los;
      e.aim = lerpAngle(e.aim, math.atan2(dy, dx), math.min(1, dt * 7));

      final range = e.preferredRange;
      var sp = 0.0;
      var mvx = 0.0;
      var mvy = 0.0;
      if (!los || d > range * 1.1) {
        sp = e.spd;
        mvx = dx / d;
        mvy = dy / d;
      } else if (d < range * 0.6) {
        sp = e.spd * 0.7;
        mvx = -dx / d;
        mvy = -dy / d;
      }
      // Strafe a little so they feel alive.
      if (sp == 0) {
        mvx = -dy / d * 0.6;
        mvy = dx / d * 0.6;
        sp = e.spd * 0.42;
      }

      for (var j = 0; j < enemies.length; j++) {
        if (j == i) continue;
        final o = enemies[j];
        final ox = e.x - o.x;
        final oy = e.y - o.y;
        final od = math.sqrt(ox * ox + oy * oy);
        if (od > 0.001 && od < 30) {
          mvx += ox / od * 0.9;
          mvy += oy / od * 0.9;
        }
      }
      final ml = math.sqrt(mvx * mvx + mvy * mvy);
      if (ml > 0.001 && sp > 0) {
        mvx /= ml;
        mvy /= ml;
        if (e.escapeT > 0) {
          e.escapeT -= dt;
          _moveEntity(e, -mvy * sp * e.escapeDir, mvx * sp * e.escapeDir, dt);
          e.walk += dt * 9;
        } else {
          final bx = e.x;
          final by = e.y;
          _moveEntity(e, mvx * sp, mvy * sp, dt);
          if ((e.x - bx).abs() < 0.06 && (e.y - by).abs() < 0.06) {
            e.stuck += dt;
            if (e.stuck > 0.22) {
              e.stuck = 0;
              e.escapeT = 0.85;
              e.escapeDir = math.Random().nextBool() ? 1 : -1;
            }
          } else {
            e.stuck = 0;
            e.walk += dt * 9;
          }
        }
      }

      e.fireCd -= dt;
      if (e.burstLeft > 0) {
        e.burstT -= dt;
        if (e.burstT <= 0) {
          _enemyShoot(e, d);
          e.burstLeft--;
          e.burstT = 0.12;
        }
      } else if (los && d < _enemyRange(e) && e.fireCd <= 0) {
        switch (e.kind) {
          case EnemyKind.heavy:
            e.burstLeft = 3;
            e.burstT = 0;
          case EnemyKind.sniper:
            _enemyShoot(e, d);
            e.fireCd = 2.6;
          case EnemyKind.grunt:
            _enemyShoot(e, d);
            e.fireCd = 1.15 + math.Random().nextDouble() * 0.9 - math.min(0.4, wave * 0.04);
          case EnemyKind.scout:
            _enemyShoot(e, d);
            e.fireCd = 0.75 + math.Random().nextDouble() * 0.6;
        }
      }
    }
    enemies.removeWhere((e) => !e.alive);
  }

  double _enemyRange(Enemy e) => switch (e.kind) {
    EnemyKind.grunt => 470,
    EnemyKind.scout => 330,
    EnemyKind.heavy => 420,
    EnemyKind.sniper => 640,
  };

  void _enemyShoot(Enemy e, double d) {
    final lead = math.min(0.5, d / 480);
    final tx = player.x + player.vx * lead * 0.85;
    final ty = player.y + player.vy * lead * 0.85;
    final aa = math.atan2(ty - e.y, tx - e.x) + (math.Random().nextDouble() - 0.5) * 0.17;
    final speed = switch (e.kind) {
      EnemyKind.sniper => 760.0,
      EnemyKind.heavy => 440.0,
      _ => 500.0,
    };
    bullets.add(
      Bullet(
        x: e.x + math.cos(aa) * 18,
        y: e.y + math.sin(aa) * 18,
        vx: math.cos(aa) * speed,
        vy: math.sin(aa) * speed,
        dmg: switch (e.kind) {
          EnemyKind.sniper => 20.0,
          EnemyKind.heavy => 11.0,
          EnemyKind.scout => 6.0,
          EnemyKind.grunt => 7.5,
        },
        fromPlayer: false,
        color: const Color(0xFFFF8C6E),
        width: e.kind == EnemyKind.sniper ? 2.6 : 2.4,
        life: 1.7,
      ),
    );
    e.muzzle = 0.06;
  }

  void _updateBullets(double dt) {
    for (var i = bullets.length - 1; i >= 0; i--) {
      final b = bullets[i];
      b.life -= dt;
      var hit = false;
      for (var s = 0; s < 2 && !hit; s++) {
        b.x += b.vx * dt / 2;
        b.y += b.vy * dt / 2;
        if (b.x < 0 || b.y < 0 || b.x > CityWorld.size || b.y > CityWorld.size) {
          hit = true;
          break;
        }
        if (world.pointBlocked(b.x, b.y)) {
          hit = true;
          for (var p = 0; p < 3; p++) {
            particles.add(
              Particle(
                x: b.x,
                y: b.y,
                vx: (math.Random().nextDouble() - 0.5) * 160,
                vy: (math.Random().nextDouble() - 0.5) * 160,
                life: 0.18,
                color: const Color(0xFFFFE6A0),
                size: 1.8,
              ),
            );
          }
          break;
        }
        if (b.fromPlayer) {
          for (final e in enemies) {
            if (!e.alive) continue;
            final dd = hypot2(e.x - b.x, e.y - b.y);
            if (dd < e.r + 6) {
              _hurtEnemy(e, b.dmg);
              hit = true;
              break;
            }
          }
        } else {
          final dd = hypot2(player.x - b.x, player.y - b.y);
          if (dd < player.r + 4) {
            _hurtPlayer(b.dmg);
            hit = true;
          }
        }
      }
      if (hit || b.life <= 0) bullets.removeAt(i);
    }
  }

  void _updateGrenades(double dt) {
    for (var i = grenades.length - 1; i >= 0; i--) {
      final n = grenades[i];
      n.fuse -= dt;
      n.spin += dt * 12;
      final nx = n.x + n.vx * dt;
      final ny = n.y + n.vy * dt;
      if (world.blocked(nx, n.y, 5)) {
        n.vx *= -0.45;
      } else {
        n.x = nx;
      }
      if (world.blocked(n.x, ny, 5)) {
        n.vy *= -0.45;
      } else {
        n.y = ny;
      }
      n.vx *= 1 - 1.4 * dt;
      n.vy *= 1 - 1.4 * dt;
      n.x = clampD(n.x, 6, CityWorld.size - 6);
      n.y = clampD(n.y, 6, CityWorld.size - 6);
      if (n.fuse <= 0) {
        _explode(n.x, n.y);
        grenades.removeAt(i);
      }
    }
  }

  void _updateParticles(double dt) {
    for (var i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vx *= 1 - p.drag * dt;
      p.vy *= 1 - p.drag * dt;
      if (p.life <= 0) particles.removeAt(i);
    }
    for (var i = smoke.length - 1; i >= 0; i--) {
      final s = smoke[i];
      s.life -= dt;
      s.size += dt * 26;
      if (s.life <= 0) smoke.removeAt(i);
    }
  }

  void _updatePickups(double dt) {
    for (var i = pickups.length - 1; i >= 0; i--) {
      final p = pickups[i];
      p.t += dt;
      final d = hypot2(p.x - player.x, p.y - player.y);
      if (d < 28) {
        if (p.kind == PickupKind.health) {
          player.hp = math.min(player.maxHp, player.hp + 28);
          floaters.add(FloatText(x: p.x, y: p.y - 10, text: '+28', color: const Color(0xFF7EF0A8)));
        } else {
          player.ammo = player.mag;
          player.reloadT = 0;
          floaters.add(FloatText(x: p.x, y: p.y - 10, text: 'ذخيرة', color: const Color(0xFF8FC8FF)));
        }
        pickups.removeAt(i);
      }
    }
  }

  void _updateWaves(double dt) {
    if (spawnLeft > 0) {
      spawnTimer -= dt;
      if (spawnTimer <= 0) {
        if (enemies.length < 10) {
          _spawnEnemy();
          spawnLeft--;
          spawnTimer = math.max(0.3, 1.0 - wave * 0.05);
        } else {
          spawnTimer = 0.5;
        }
      }
    } else if (enemies.isEmpty) {
      betweenTimer -= dt;
      if (betweenTimer <= 0) {
        wave++;
        spawnLeft = 3 + wave * 2;
        spawnTimer = 0.3;
        betweenTimer = 2.4;
        if (wave > 1) score += 200;
        banners.add(GameBanner('الموجة $wave'));
      }
    }
  }

  void _spawnEnemy() {
    for (var i = 0; i < 60; i++) {
      final a = math.Random().nextDouble() * kTau;
      final d = 430 + math.Random().nextDouble() * 350;
      final x = clampD(player.x + math.cos(a) * d, 40, CityWorld.size - 40);
      final y = clampD(player.y + math.sin(a) * d, 40, CityWorld.size - 40);
      if (world.blocked(x, y, 14)) continue;
      if (!world.hasLineOfSight(player.x, player.y, x, y) && i < 30) continue;
      enemies.add(_makeEnemy(x, y));
      return;
    }
  }

  Enemy _makeEnemy(double x, double y) {
    final roll = math.Random().nextDouble();
    final kind = wave >= 4 && roll < 0.16
        ? EnemyKind.sniper
        : wave >= 3 && roll < 0.40
        ? EnemyKind.heavy
        : wave >= 2 && roll < 0.66
        ? EnemyKind.scout
        : EnemyKind.grunt;
    final baseHp = switch (kind) {
      EnemyKind.scout => 46.0,
      EnemyKind.grunt => 62.0,
      EnemyKind.heavy => 150.0,
      EnemyKind.sniper => 78.0,
    };
    final speed = switch (kind) {
      EnemyKind.scout => 148.0,
      EnemyKind.grunt => 112.0,
      EnemyKind.heavy => 88.0,
      EnemyKind.sniper => 96.0,
    };
    return Enemy(
      kind: kind,
      x: x,
      y: y,
      hp: baseHp + wave * 9,
      spd: speed + math.min(34, wave * 2.5),
    );
  }

  // ------------------------------------------------------------- test hooks

  @visibleForTesting
  void debugSpawnEnemyAt(double x, double y) => enemies.add(_makeEnemy(x, y));

  @visibleForTesting
  void debugClearEnemies() {
    enemies.clear();
    spawnLeft = 0;
  }

  @visibleForTesting
  void debugDamagePlayer(double dmg) => _hurtPlayer(dmg);

  @visibleForTesting
  void debugExplodeAt(double x, double y) => _explode(x, y);

  @visibleForTesting
  void debugSetWave(int value) => wave = value;
}
