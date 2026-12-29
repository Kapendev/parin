// ---
// Copyright 2026 Alexandros F. G. Kapretsos
// SPDX-License-Identifier: MIT
// Email: alexandroskapretsos@gmail.com
// Project: https://github.com/Kapendev/parin
// ---

// TODO: Move it to parin.joka.game one day and just add the drawing functions to parin.engine.

/// The `juice` module provides game feel helpers.
/// It includes particles, hitstop, floating text, knockback, ...
///
/// Typical usage:
///
/// ```d
/// import parin;
/// import parin.juice;
///
/// Camera camera;
/// Juice juice;
///
/// bool update(float dt) {
///     camera.updateShake(dt);
///     auto gameDt = juice.update(dt, camera);
///     if (gameDt > 0) {
///         // Update gameplay with `gameDt`.
///     }
///     with (Attached(camera)) {
///         drawJuiceWorld(juice);
///     }
///     drawJuiceOverlay(juice);
///     return false;
/// }
/// ```
module parin.juice;

import parin.engine;

/// The default maximum number of particles.
enum defaultJuiceParticleCapacity = 512;
/// The default maximum number of floating texts.
enum defaultJuiceFloatingTextCapacity = 24;
/// The default maximum length of a floating text.
enum defaultJuiceFloatingTextBufferSize = 32;

/// The shape used when drawing a particle.
enum JuiceParticleShape : ubyte {
    square, /// A rotating square.
    circle, /// A filled circle.
    spark,  /// A line that points opposite of the velocity.
}

/// A single particle. The position is the center of the particle.
struct JuiceParticle {
    Vec2 position;                                        /// The center position of the particle.
    Vec2 velocity;                                        /// The velocity of the particle.
    Vec2 acceleration;                                    /// The acceleration applied every frame.
    Vec2 size = Vec2(2.0f);                               /// The size of the particle at the start.
    Vec2 endSize = Vec2(0.5f);                            /// The size of the particle at the end.
    Rgba startColor = white;                              /// The color of the particle at the start.
    Rgba endColor = white.alpha(0);                       /// The color of the particle at the end.
    float lifetime = 0.5f;                                /// The total time the particle lives, in seconds.
    float life = 0.5f;                                    /// The remaining time the particle lives, in seconds.
    float drag = 0.0f;                                    /// How quickly the velocity is lost.
    float rotation = 0.0f;                                /// The current rotation, in degrees.
    float rotationSpeed = 0.0f;                           /// The rotation speed, in degrees per second.
    JuiceParticleShape shape = JuiceParticleShape.square; /// The shape used when drawing.
    TextureId texture;                                    /// An optional texture drawn instead of the shape.
    Rect textureArea;                                     /// The source area of `texture`. Empty means the whole texture.

    // @--
    @safe nothrow @nogc:

    /// Updates the particle.
    void update(float dt) {
        velocity += acceleration * dt;
        if (drag > 0.0f) velocity *= max(0.0f, 1.0f - drag * dt);
        position += velocity * dt;
        rotation += rotationSpeed * dt;
        life -= dt;
    }
}

/// A fixed-size particle pool with a few ready-made effects.
struct JuiceParticles {
    StaticArray!(JuiceParticle, defaultJuiceParticleCapacity) _items;
    Sz _count;
    Sz _cursor;

    // @--
    @safe nothrow @nogc:

    /// Returns the number of active particles.
    Sz length() {
        return _count;
    }

    /// Removes every particle.
    void clear() {
        _count = 0;
        _cursor = 0;
    }

    /// Returns an empty particle. Reuses the oldest one when the pool is full.
    @trusted
    ref JuiceParticle emit() {
        Sz index;
        if (_count < _items.length) {
            index = _count;
            _count += 1;
        } else {
            index = _cursor;
            _cursor += 1;
            if (_cursor >= _items.length) _cursor = 0;
        }
        _items[index] = JuiceParticle.init;
        return _items[index];
    }

    /// Updates every particle and removes the dead ones.
    void update(float dt) {
        Sz i = 0;
        while (i < _count) {
            _items[i].update(dt);
            if (_items[i].life <= 0.0f) {
                _count -= 1;
                if (i != _count) _items[i] = _items[_count];
            } else {
                i += 1;
            }
        }
    }

    /// Emits a fast, short-lived spark in the given direction.
    void spark(Vec2 position, Vec2 direction, int count = 8, Rgba color = yellow, float speed = 180.0f, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        auto base = direction.normalize();
        if (base.isZero) base = Vec2(0.0f, -1.0f);
        foreach (i; 0 .. count) {
            auto angle = (randf - 0.5f) * 1.2f;
            auto dir = base.rotate(angle);
            auto particleSpeed = speed * (0.5f + randf);
            auto particleSize = texture.isValid
                ? (textureArea.hasSize ? textureArea.size : texture.size)
                : Vec2(2.0f + randf * 2.0f, 1.0f + randf);
            auto particleColor = texture.isValid ? white : color;
            spawn(
                position,
                dir * particleSpeed,
                Vec2(0.0f, 450.0f),
                particleSize * size,
                Vec2(0.5f) * size,
                particleColor,
                particleColor.alpha(0),
                0.25f + randf * 0.25f,
                0.5f,
                0.0f,
                0.0f,
                JuiceParticleShape.spark,
                texture,
                textureArea,
            );
        }
    }

    /// Emits a burst of fire, sparks, and smoke.
    void explosion(Vec2 position, float radius = 24.0f, int count = 24, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        alias Colors(Sz N) = StaticArray!(Rgba, N);

        auto starts = Colors!4(white, yellow, orange, white);
        auto ends = Colors!4(orange, red, maroon, orange);

        foreach (i; 0 .. count) {
            auto angle = cast(float) (randf * 2.0 * pi);
            auto dir = Vec2(cos(angle), sin(angle));
            auto speed = radius * (4.0f + randf * 7.0f);
            auto start = starts[i % starts.length];
            auto end = ends[i % ends.length].alpha(0);
            auto particleSize = texture.isValid
                ? (textureArea.hasSize ? textureArea.size : texture.size)
                : Vec2(2.0f + randf * 3.0f);
            auto particleColor = texture.isValid ? white : start;
            spawn(
                position + dir * (randf * radius * 0.35f),
                dir * speed,
                Vec2(0.0f, 520.0f),
                particleSize * size,
                Vec2(0.5f) * size,
                particleColor,
                particleColor.alpha(0),
                0.25f + randf * 0.35f,
                1.2f,
                0.0f,
                -720.0f + randf * 1440.0f,
                JuiceParticleShape.square,
                texture,
                textureArea,
            );
        }
        spark(position, Vec2(0.0f, -1.0f), count / 3 + 2, yellow, radius * 10.0f, size, texture, textureArea);
        smoke(position, count / 6 + 2, gray, size, texture, textureArea);
    }

    /// Emits soft smoke that rises and grows.
    void smoke(Vec2 position, int count = 6, Rgba color = gray, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        foreach (i; 0 .. count) {
            auto angle = cast(float) (randf * 2.0 * pi);
            auto dir = Vec2(cos(angle), sin(angle));
            auto particleSize = texture.isValid
                ? (textureArea.hasSize ? textureArea.size : texture.size)
                : Vec2(4.0f + randf * 4.0f);
            auto particleEndSize = texture.isValid
                ? (textureArea.hasSize ? textureArea.size : texture.size)
                : Vec2(14.0f + randf * 10.0f);
            auto particleColor = texture.isValid ? white : color;
            spawn(
                position + dir * (randf * 4.0f),
                dir * (8.0f + randf * 16.0f) + Vec2(0.0f, -20.0f),
                Vec2(0.0f, -14.0f),
                particleSize * size,
                particleEndSize * size,
                particleColor.alpha(110),
                particleColor.alpha(0),
                0.7f + randf * 0.6f,
                1.4f,
                0.0f,
                0.0f,
                JuiceParticleShape.circle,
                texture,
                textureArea,
            );
        }
    }

    /// Emits confetti. An empty palette uses the default rainbow.
    void confetti(Vec2 position, int count = 24, Rgba[] palette = null, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        alias Colors(Sz N) = StaticArray!(Rgba, N);

        auto whiteColors = Colors!1(white);
        auto rainbowColors = Colors!6(red, orange, yellow, green, blue, pink);
        Rgba[] colors = palette.length > 0
            ? palette
            : texture.isValid ? whiteColors.items : rainbowColors.items;

        foreach (i; 0 .. count) {
            auto color = colors[i % colors.length];
            auto angle = cast(float) (randf * 2.0 * pi);
            auto dir = Vec2(cos(angle), sin(angle));
            auto particleSize = texture.isValid
                ? (textureArea.hasSize ? textureArea.size : texture.size)
                : Vec2(2.0f + randf * 3.0f, 3.0f + randf * 3.0f);
            spawn(
                position + Vec2(dir.x * 4.0f, 0.0f),
                Vec2(dir.x * (40.0f + randf * 70.0f), -(80.0f + randf * 100.0f)),
                Vec2(0.0f, 420.0f),
                particleSize * size,
                (texture.isValid ? particleSize * 0.25f : Vec2(1.0f)) * size,
                color,
                color.alpha(180),
                1.2f + randf * 0.8f,
                0.8f,
                randf * 360.0f,
                -720.0f + randf * 1440.0f,
                JuiceParticleShape.square,
                texture,
                textureArea,
            );
        }
    }

    /// Emits a puff of dust in the given direction.
    void dust(Vec2 position, Vec2 direction, int count = 6, Rgba color = gray4, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        auto base = direction.normalize();
        if (base.isZero) base = Vec2(1.0f, 0.0f);
        foreach (i; 0 .. count) {
            auto angle = (randf - 0.5f) * 1.0f;
            auto dir = base.rotate(angle);
            spawn(
                position + Vec2(0.0f, -randf * 2.0f),
                dir * (20.0f + randf * 40.0f) + Vec2(0.0f, -20.0f),
                Vec2(0.0f, 140.0f),
                (texture.isValid ? (textureArea.hasSize ? textureArea.size : texture.size) : Vec2(2.0f + randf * 3.0f)) * size,
                (texture.isValid ? (textureArea.hasSize ? textureArea.size : texture.size) * 0.5f : Vec2(1.0f)) * size,
                color.alpha(160),
                color.alpha(0),
                0.25f + randf * 0.2f,
                2.0f,
                0.0f,
                0.0f,
                JuiceParticleShape.circle,
                texture,
                textureArea,
            );
        }
    }

    /// Emits twinkling sparks.
    void sparkle(Vec2 position, int count = 8, Rgba color = yellow, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        foreach (i; 0 .. count) {
            auto angle = cast(float) (randf * 2.0 * pi);
            auto dir = Vec2(cos(angle), sin(angle));
            spawn(
                position + dir * (randf * 8.0f),
                dir * (10.0f + randf * 20.0f),
                Vec2(0.0f, 20.0f),
                (texture.isValid ? (textureArea.hasSize ? textureArea.size : texture.size) : Vec2(1.0f + randf * 2.0f)) * size,
                Vec2(0.0f),
                color,
                color.alpha(0),
                0.4f + randf * 0.4f,
                0.5f,
                0.0f,
                0.0f,
                JuiceParticleShape.circle,
                texture,
                textureArea,
            );
        }
    }

    /// Spawns a particle with the given properties.
    void spawn(
        Vec2 position,
        Vec2 velocity,
        Vec2 acceleration,
        Vec2 size,
        Vec2 endSize,
        Rgba startColor,
        Rgba endColor,
        float lifetime,
        float drag = 0.0f,
        float rotation = 0.0f,
        float rotationSpeed = 0.0f,
        JuiceParticleShape shape = JuiceParticleShape.square,
        TextureId texture = TextureId(),
        Rect textureArea = Rect()
    ) {
        auto particle = &emit();
        particle.position = position;
        particle.velocity = velocity;
        particle.acceleration = acceleration;
        particle.size = size;
        particle.endSize = endSize;
        particle.startColor = startColor;
        particle.endColor = endColor;
        particle.lifetime = lifetime;
        particle.life = lifetime;
        particle.drag = drag;
        particle.rotation = rotation;
        particle.rotationSpeed = rotationSpeed;
        particle.shape = shape;
        particle.texture = texture;
        particle.textureArea = textureArea;
    }
}

/// A single floating text. The text is copied into a small fixed buffer.
struct JuiceFloatingText {
    Vec2 position;         /// The center position of the text.
    Vec2 velocity;         /// The velocity of the text.
    Rgba color = white;    /// The color of the text.
    float lifetime = 0.8f; /// The total time the text lives, in seconds.
    float life = 0.8f;     /// The remaining time the text lives, in seconds.
    float scale = 1.0f;    /// The scale of the text.
    bool hasShadow = true; /// Whether the text has a one pixel shadow.
    TextureId texture;     /// An optional texture drawn before the text.
    Rect textureArea;      /// The source area of `texture`. Empty means the whole texture.

    char[defaultJuiceFloatingTextBufferSize] _textBuffer;
    ubyte _textLength;

    // @--
    @safe nothrow @nogc:

    /// Returns the text.
    @trusted
    IStr text() {
        return _textBuffer[0 .. _textLength];
    }

    /// Copies the given text into the floating text.
    void setText(IStr value) {
        auto length = min(value.length, _textBuffer.length);
        foreach (i; 0 .. length) _textBuffer[i] = value[i];
        _textLength = cast(ubyte) length;
    }

    /// Updates the floating text.
    void update(float dt) {
        position += velocity * dt;
        velocity *= max(0.0f, 1.0f - 3.0f * dt);
        life -= dt;
    }
}

/// A fixed-size pool of floating texts.
struct JuiceFloatingTexts {
    StaticArray!(JuiceFloatingText, defaultJuiceFloatingTextCapacity) _items;
    Sz _count;
    Sz _cursor;

    // @--
    @safe nothrow @nogc:

    /// Returns the number of active floating texts.
    Sz length() {
        return _count;
    }

    /// Removes every floating text.
    void clear() {
        _count = 0;
        _cursor = 0;
    }

    /// Adds a floating text that moves up and fades out.
    void add(Vec2 position, IStr text, Rgba color = white, float lifetime = 0.8f, float scale = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        if (lifetime <= 0.0f) return;
        Sz index;
        if (_count < _items.length) {
            index = _count;
            _count += 1;
        } else {
            index = _cursor;
            _cursor += 1;
            if (_cursor >= _items.length) _cursor = 0;
        }
        auto item = &_items[index];
        *item = JuiceFloatingText.init;
        item.position = position;
        item.velocity = Vec2(-20.0f + randf * 40.0f, -40.0f);
        item.color = color;
        item.lifetime = lifetime;
        item.life = lifetime;
        item.scale = scale;
        item.texture = texture;
        item.textureArea = textureArea;
        item.setText(text);
    }

    /// Adds a floating number that moves up and fades out. Useful for damage.
    void addNumber(Vec2 position, long value, Rgba color = white, float lifetime = 0.8f, float scale = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        char[defaultJuiceFloatingTextBufferSize] buffer;
        auto result = buffer[];
        result.copyStr(signedToStr(value));
        add(position, result, color, lifetime, scale, texture, textureArea);
    }

    /// Updates every floating text and removes the dead ones.
    void update(float dt) {
        Sz i = 0;
        while (i < _count) {
            _items[i].update(dt);
            if (_items[i].life <= 0.0f) {
                _count -= 1;
                if (i != _count) _items[i] = _items[_count];
            } else {
                i += 1;
            }
        }
    }
}

/// Freezes gameplay for a short time.
struct JuiceHitstop {
    float life = 0.0f;     /// The remaining freeze time, in seconds.
    float lifetime = 0.0f; /// The total freeze time, in seconds.
    Rgba color = white;    /// The color drawn over the screen while frozen.

    // @--
    @safe nothrow @nogc:

    /// Starts a freeze. A shorter freeze does not replace a longer one.
    void trigger(float duration = 0.08f, Rgba newColor = white.alpha(96)) {
        if (duration <= 0.0f) return;
        if (life <= 0.0f) lifetime = duration;
        else lifetime = max(lifetime, duration);
        life = max(life, duration);
        color = newColor;
    }

    /// Returns the gameplay delta time. Zero while frozen.
    float update(float dt) {
        if (life <= 0.0f) return dt;
        life = max(0.0f, life - dt);
        return 0.0f;
    }

    /// Returns true while the freeze is active.
    bool isActive() {
        return life > 0.0f;
    }

    /// Stops the freeze immediately.
    void clear() {
        life = 0.0f;
        lifetime = 0.0f;
    }
}

/// A fading color drawn over the screen.
struct JuiceFlash {
    Rgba color = white;    /// The color of the flash.
    float life = 0.0f;     /// The remaining flash time, in seconds.
    float lifetime = 0.0f; /// The total flash time, in seconds.

    // @--
    @safe nothrow @nogc:

    /// Starts a flash. A shorter flash does not replace a longer one.
    void trigger(Rgba color = white, float duration = 0.12f) {
        if (duration <= 0.0f) return;
        this.color = color;
        if (life <= 0.0f) lifetime = duration;
        else lifetime = max(lifetime, duration);
        life = max(life, duration);
    }

    /// Updates the flash.
    void update(float dt) {
        if (life > 0.0f) life = max(0.0f, life - dt);
    }

    /// Returns true while the flash is active.
    bool isActive() {
        return life > 0.0f;
    }

    /// Stops the flash immediately.
    void clear() {
        life = 0.0f;
        lifetime = 0.0f;
    }
}

/// A short squash and stretch effect. Read the `scale` field to scale a sprite.
struct JuiceSquash {
    Vec2 scale = Vec2(1.0f); /// The current scale to apply to a sprite.
    float life = 0.0f;       /// The remaining time, in seconds.
    float lifetime = 0.0f;   /// The total time, in seconds.
    float strength = 0.0f;   /// The maximum amount of squash.

    // @--
    @safe nothrow @nogc:

    /// Starts a squash. Negative strength creates a stretch first.
    void trigger(float strength = 0.35f, float duration = 0.2f) {
        if (duration <= 0.0f) return;
        this.strength = strength;
        lifetime = duration;
        life = duration;
    }

    /// Updates the scale.
    void update(float dt) {
        if (life <= 0.0f) {
            scale = Vec2(1.0f);
            return;
        }
        life = max(0.0f, life - dt);
        auto progress = lifetime > 0.0f ? life / lifetime : 0.0f;
        auto amount = strength * progress * cos((1.0f - progress) * cast(float) (2.0 * pi));
        scale = Vec2(1.0f + amount, 1.0f - amount);
    }

    /// Returns true while the effect is active.
    bool isActive() {
        return life > 0.0f;
    }

    /// Stops the effect immediately.
    void clear() {
        life = 0.0f;
        lifetime = 0.0f;
        strength = 0.0f;
        scale = Vec2(1.0f);
    }
}

/// A directional camera punch.
struct JuiceCameraKick {
    Vec2 direction;        /// The normalized direction of the kick.
    float strength = 0.0f; /// The size of the kick, in pixels.
    float life = 0.0f;     /// The remaining time, in seconds.
    float lifetime = 0.0f; /// The total time, in seconds.
    Vec2 appliedOffset;    /// The offset that was applied to the camera last time.

    // @--
    @safe nothrow @nogc:

    /// Starts a kick.
    void trigger(Vec2 direction, float strength = 6.0f, float duration = 0.12f) {
        if (duration <= 0.0f) return;
        auto normalized = direction.normalize();
        this.direction = normalized.isZero ? Vec2(1.0f, 0.0f) : normalized;
        this.strength = strength;
        lifetime = duration;
        life = duration;
    }

    /// Updates the kick timer.
    void update(float dt) {
        if (life > 0.0f) life = max(0.0f, life - dt);
    }

    /// Returns the current offset. Returns zero when the kick is over.
    Vec2 offset() {
        if (life <= 0.0f || lifetime <= 0.0f) return Vec2();
        return direction * (strength * (life / lifetime));
    }

    /// Applies the current offset to the camera. The previous offset is removed first,
    /// so this can be called every frame without accumulating.
    void apply(ref Camera camera) {
        camera.offset -= appliedOffset;
        appliedOffset = offset;
        camera.offset += appliedOffset;
    }

    /// Returns true while the kick is active.
    bool isActive() {
        return life > 0.0f;
    }

    /// Stops the kick immediately. The next `apply` call removes the old offset.
    void clear() {
        life = 0.0f;
        lifetime = 0.0f;
        strength = 0.0f;
    }
}

/// An aggregate of all the juice effects.
struct Juice {
    JuiceParticles particles;         /// The particle pool.
    JuiceFloatingTexts floatingTexts; /// The floating text pool.
    JuiceHitstop hitstop;             /// The hitstop state.
    JuiceFlash flash;                 /// The screen flash state.
    JuiceSquash squash;               /// The squash and stretch state.
    JuiceCameraKick cameraKick;       /// The camera kick state.

    // @--
    @safe nothrow @nogc:

    /// Updates every effect and returns the gameplay delta time. Zero while hitstop is active.
    float update(float dt) {
        auto gameplayDt = hitstop.update(dt);
        flash.update(dt);
        squash.update(dt);
        cameraKick.update(dt);
        if (gameplayDt > 0.0f) {
            particles.update(gameplayDt);
            floatingTexts.update(gameplayDt);
        }
        return gameplayDt;
    }

    /// Updates every effect, applies the camera kick, and returns the gameplay delta time.
    float update(float dt, ref Camera camera) {
        auto gameplayDt = update(dt);
        cameraKick.apply(camera);
        return gameplayDt;
    }

    /// Applies the camera kick. Use this if you call `update` without a camera.
    void applyCamera(ref Camera camera) {
        cameraKick.apply(camera);
    }

    /// Returns true while hitstop is active.
    bool isFrozen() {
        return hitstop.isActive;
    }

    /// Returns a knockback impulse pointing away from `source`.
    static Vec2 knockback(Vec2 position, Vec2 source, float force, float lift = 0.25f) {
        auto direction = source.directionTo(position);
        if (direction.isZero) direction = Vec2(0.0f, -1.0f);
        direction = (direction + Vec2(0.0f, -lift)).normalize();
        return direction * force;
    }

    /// Removes every effect.
    void clear() {
        particles.clear();
        floatingTexts.clear();
        hitstop.clear();
        flash.clear();
        squash.clear();
        cameraKick.clear();
    }

    /// Starts hitstop and triggers a short flash.
    void freeze(float duration = 0.08f, Rgba color = white.alpha(96)) {
        hitstop.trigger(duration, color);
        flash.trigger(color.a < 128 ? color.alpha(128) : color, max(duration, 0.1f));
    }

    /// Starts a screen flash.
    void flashScreen(Rgba color = white, float duration = 0.12f) {
        flash.trigger(color, duration);
    }

    /// Starts a squash and stretch effect.
    void bounce(float strength = 0.35f, float duration = 0.2f) {
        squash.trigger(strength, duration);
    }

    /// Starts a directional camera kick.
    void kickCamera(Vec2 direction, float strength = 6.0f, float duration = 0.12f) {
        cameraKick.trigger(direction, strength, duration);
    }

    /// Shakes the camera. This uses the existing camera shake system.
    void shakeCamera(ref Camera camera, float strength = 6.0f, float duration = 0.2f) {
        camera.shake(strength, duration);
    }

    /// Adds a floating text.
    void floatText(Vec2 position, IStr text, Rgba color = white, float lifetime = 0.8f, float scale = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        floatingTexts.add(position, text, color, lifetime, scale, texture, textureArea);
    }

    /// Adds a floating number. Useful for damage.
    void floatNumber(Vec2 position, long value, Rgba color = white, float lifetime = 0.8f, float scale = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        floatingTexts.addNumber(position, value, color, lifetime, scale, texture, textureArea);
    }

    /// Emits a fast, short-lived spark.
    void spark(Vec2 position, Vec2 direction, int count = 8, Rgba color = yellow, float speed = 180.0f, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        particles.spark(position, direction, count, color, speed, size, texture, textureArea);
    }

    /// Emits a burst of fire, sparks, and smoke.
    void explosion(Vec2 position, float radius = 24.0f, int count = 24, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        particles.explosion(position, radius, count, size, texture, textureArea);
    }

    /// Emits soft smoke.
    void smoke(Vec2 position, int count = 6, Rgba color = gray, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        particles.smoke(position, count, color, size, texture, textureArea);
    }

    /// Emits colorful confetti.
    void confetti(Vec2 position, int count = 24, Rgba[] palette = null, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        particles.confetti(position, count, palette, size, texture, textureArea);
    }

    /// Emits dust.
    void dust(Vec2 position, Vec2 direction, int count = 6, Rgba color = gray4, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        particles.dust(position, direction, count, color, size, texture, textureArea);
    }

    /// Emits twinkling sparks.
    void sparkle(Vec2 position, int count = 8, Rgba color = yellow, float size = 1.0f, TextureId texture = TextureId(), Rect textureArea = Rect()) {
        particles.sparkle(position, count, color, size, texture, textureArea);
    }
}

// @--
@safe nothrow @nogc:

/// Draws a single particle.
void drawJuiceParticle(ref JuiceParticle particle) {
    auto progress = particle.lifetime > 0.0f ? clamp(1.0f - particle.life / particle.lifetime, 0.0f, 1.0f) : 1.0f;
    auto color = toRgba(lerp(toVec(particle.startColor), toVec(particle.endColor), progress));
    auto size = lerp(particle.size, particle.endSize, progress);
    if (particle.texture.isValid) {
        auto area = particle.textureArea.hasSize ? particle.textureArea : Rect(Vec2(), particle.texture.size);
        auto scale = area.size.isZero ? Vec2(1.0f) : size / area.size;
        auto options = DrawOptions(scale, Hook.center);
        options.color = color;
        options.rotation = particle.rotation;
        drawTextureArea(particle.texture, area, particle.position, options);
        return;
    }
    final switch (particle.shape) {
        case JuiceParticleShape.square:
            auto area = Rect(particle.position, size);
            drawRect(area, color, -1.0f, size * 0.5f, particle.rotation);
            break;
        case JuiceParticleShape.circle:
            drawCirc(particle.position, size.x * 0.5f, color);
            break;
        case JuiceParticleShape.spark:
            auto direction = particle.velocity.normalize();
            if (direction.isZero) direction = Vec2(1.0f, 0.0f);
            drawLine(particle.position, particle.position - direction * size.x, color, max(1.0f, size.y));
            break;
    }
}

/// Draws a single floating text.
void drawJuiceFloatingText(ref JuiceFloatingText item) {
    if (item._textLength == 0 && !item.texture.isValid) return;
    auto fade = item.lifetime > 0.0f ? clamp(item.life / (item.lifetime * 0.35f), 0.0f, 1.0f) : 0.0f;
    auto textColor = item.color.alpha(cast(ubyte) (item.color.a * fade));
    auto options = DrawOptions(Vec2(item.scale), Hook.center);
    options.color = textColor;
    // Optional leading texture.
    Vec2 iconSize = Vec2();
    if (item.texture.isValid) {
        auto area = item.textureArea.hasSize ? item.textureArea : Rect(Vec2(), item.texture.size);
        auto iconHeight = item.scale * 12.0f;
        auto iconScale = area.size.y > 0.0f ? iconHeight / area.size.y : 1.0f;
        iconSize = area.size * iconScale;
    }
    auto textSize = measureTextSize(engineFont, item.text, DrawOptions(Vec2(item.scale)));
    auto gap = 2.0f;
    auto totalWidth = iconSize.x + (iconSize.x > 0.0f ? gap : 0.0f) + textSize.x;
    auto iconCenter = item.position + Vec2(-totalWidth * 0.5f + iconSize.x * 0.5f, 0.0f);
    auto textCenter = item.position + Vec2(totalWidth * 0.5f - textSize.x * 0.5f, 0.0f);
    // Shadow.
    if (item.hasShadow) {
        if (item.texture.isValid) {
            auto area = item.textureArea.hasSize ? item.textureArea : Rect(Vec2(), item.texture.size);
            auto iconHeight = item.scale * 12.0f;
            auto iconScale = area.size.y > 0.0f ? iconHeight / area.size.y : 1.0f;
            auto shadowOpts = DrawOptions(Vec2(iconScale), Hook.center);
            shadowOpts.color = black.alpha(textColor.a);
            drawTextureArea(item.texture, area, iconCenter + Vec2(1.0f, 1.0f), shadowOpts);
        }
        if (item._textLength > 0) {
            auto shadowOptions = options;
            shadowOptions.color = black.alpha(textColor.a);
            drawText(item.text, textCenter + Vec2(1.0f, 1.0f), shadowOptions);
        }
    }
    // Foreground.
    if (item.texture.isValid) {
        auto area = item.textureArea.hasSize ? item.textureArea : Rect(Vec2(), item.texture.size);
        auto iconHeight = item.scale * 12.0f;
        auto iconScale = area.size.y > 0.0f ? iconHeight / area.size.y : 1.0f;
        auto texOpts = DrawOptions(Vec2(iconScale), Hook.center);
        texOpts.color = textColor;
        drawTextureArea(item.texture, area, iconCenter, texOpts);
    }
    if (item._textLength > 0) {
        drawText(item.text, textCenter, options);
    }
}

/// Draws particles and floating texts.
void drawJuiceWorld(ref Juice juice) {
    foreach (ref particle; juice.particles._items[0 .. juice.particles._count]) drawJuiceParticle(particle);
    foreach (ref item; juice.floatingTexts._items[0 .. juice.floatingTexts._count]) drawJuiceFloatingText(item);
}

/// Draws the screen flash and hitstop overlay.
void drawJuiceOverlay(ref Juice juice) {
    auto alpha = cast(ubyte) 0;
    if (juice.flash.life > 0.0f && juice.flash.lifetime > 0.0f) {
        alpha = cast(ubyte) (juice.flash.color.a * (juice.flash.life / juice.flash.lifetime));
        if (alpha != 0) drawRect(Rect(Vec2(), resolution), juice.flash.color.alpha(alpha));
    }
    if (juice.hitstop.life > 0.0f && juice.hitstop.lifetime > 0.0f) {
        alpha = cast(ubyte) (juice.hitstop.color.a * (juice.hitstop.life / juice.hitstop.lifetime));
        if (alpha != 0) drawRect(Rect(Vec2(), resolution), juice.hitstop.color.alpha(alpha));
    }
}
