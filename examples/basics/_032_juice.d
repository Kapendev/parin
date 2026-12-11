/// This example shows how to use the functions inside the `parin.juice` module.
/// The module is imported automatically when using `import parin`.

import parin;

auto camera = Camera(0, 0);
auto player = Rect(Vec2(160, 90), Vec2(16));
auto playerVelocity = Vec2();
auto juice = Juice();
auto atlas = TextureId();
auto textured = false;

void ready() {
    lockResolution(320, 180);
    atlas = loadTexture("parin_atlas.png");
}

bool update(float dt) {
    if ('t'.isPressed) textured = !textured;
    auto atlas = textured ? atlas : TextureId();
    auto atlasArea = textured ? Rect(32.0, 144.0, 16.0, 16.0) : Rect();

    // Update the camera before the juice module so the camera kick is applied on top.
    camera.updateShake(dt);
    auto gameDt = juice.update(dt, camera);
    if (gameDt > 0) {
        player.position += wasd * 90.0 * gameDt + playerVelocity * gameDt;
        playerVelocity *= max(0.0, 1.0 - 8.0 * gameDt);
        player.position = Vec2(
            clamp(player.position.x, 0.0, resolution.x - player.size.x),
            clamp(player.position.y, 0.0, resolution.y - player.size.y),
        );
        if (Keyboard.space.isPressed) {
            juice.bounce(0.35);
            juice.dust(player.bottomPoint, Vec2(0.0, 1.0), 6, gray4, 1.0, atlas, atlasArea);
        }
    }

    if (Mouse.left.isPressed) {
        auto point = toScenePoint(mouse, camera);
        juice.explosion(point, 24.0, 24, 1.0, atlas, atlasArea);
        juice.floatText(point + Vec2(0, -8.0), randf < 0.5 ? "POW!" : "BAM!", yellow, 0.8, 1.0, atlas, atlasArea);
        juice.floatNumber(point + Vec2(0, 8.0), randi % 100 + 1, orange, 0.9, 1.0, atlas, atlasArea);
        juice.freeze(0.06);
        juice.flashScreen(white.alpha(64), 0.1);
    }
    if (Mouse.right.isPressed) {
        auto point = toScenePoint(mouse, camera);
        playerVelocity += Juice.knockback(player.centerPoint, point, 220.0);
        camera.shake(6.0, 0.2);
        juice.dust(player.bottomPoint, Vec2(0.0, 1.0), 10, gray4, 1.0, atlas, atlasArea);
    }

    if ('1'.isPressed) juice.spark(player.centerPoint, Vec2(0.0, -1.0), 12, yellow, 180.0, 1.0, atlas, atlasArea);
    if ('2'.isPressed) juice.smoke(player.centerPoint, 10, gray, 1.0, atlas, atlasArea);
    if ('3'.isPressed) juice.confetti(player.centerPoint, 30, null, 1.0, atlas, atlasArea);
    if ('4'.isPressed) juice.dust(player.bottomPoint, Vec2(0.0, 1.0), 10, gray4, 1.0, atlas, atlasArea);
    if ('5'.isPressed) juice.sparkle(player.centerPoint, 12, yellow, 1.0, atlas, atlasArea);
    if ('6'.isPressed) juice.freeze(0.2, white.alpha(128));
    if ('7'.isPressed) juice.confetti(player.centerPoint, 30, [blue, cyan, white]);

    with (Attached(camera)) {
        drawLine(Vec2(0.0, 150.0), Vec2(320.0, 150.0), gray1, 2.0);
        auto size = player.size * juice.squash.scale;
        auto area = Rect(player.centerPoint - size * 0.5, size);
        drawRect(area, blue);
        drawRect(Rect(area.position + size * Vec2(0.28, 0.28), size * Vec2(0.16)), white);
        drawRect(Rect(area.position + size * Vec2(0.56, 0.28), size * Vec2(0.16)), white);
        drawJuiceWorld(juice);
    }
    drawJuiceOverlay(juice);
    drawText(engineFontSmall, "Move: WASD\nLeft click: explode\nRight click: push\nSpace: bounce\nT: toggle textured\nTextured: " ~ (textured ? "on" : "off") ~ "\n\n1: spark\n2: smoke\n3: confetti\n4: dust\n5: sparkle\n6: freeze\n7: themed confetti", Vec2(8));
    return false;
}

mixin runGame!(ready, update, null);
