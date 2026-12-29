/// This example shows how to make a simple 3D game with a raycaster.
/// Walk around the room and collect all the coins.

import parin;

auto canvas = Surface();
auto player = Vec2(1.5, 1.5);
auto playerAngle = 1.49;

bool[5] isCollected;

IStr[8] room = [
    "##########",
    "#........#",
    "#..##....#",
    "#..##..#.#",
    "#......#.#",
    "#..###...#",
    "#........#",
    "##########",
];

Vec2[5] coins = [
    Vec2(8.5, 1.5),
    Vec2(1.5, 4.5),
    Vec2(8.5, 3.5),
    Vec2(4.5, 6.5),
    Vec2(8.5, 6.5),
];

bool isWall(Vec2 point) {
    return room[cast(int) point.y][cast(int) point.x] == '#';
}

Rgba mixColors(Rgba a, Rgba b, float t) {
    return Rgba(
        cast(ubyte) lerp(a.r, b.r, t),
        cast(ubyte) lerp(a.g, b.g, t),
        cast(ubyte) lerp(a.b, b.b, t),
    );
}

void drawGradient(int x, float top, float bottom, Rgba topColor, Rgba bottomColor) {
    foreach (y; max(cast(int) top, 0) .. min(cast(int) bottom, canvas.height)) {
        auto t = clamp((y - top) / (bottom - top), 0.0, 1.0);
        canvas.pixels[y * canvas.width + x] = mixColors(topColor, bottomColor, t);
    }
}

void ready() {
    lockResolution(320, 180);
    canvas = Surface(320, 180);
}

bool update(float dt) {
    // Turn with left and right. Walk with up and down.
    playerAngle += wasd.x * 2 * dt;
    auto forward = Vec2(cos(playerAngle), sin(playerAngle));
    auto right = Vec2(-forward.y, forward.x);
    auto velocity = forward * Vec2(-wasd.y * 2 * dt);
    // Move one axis at a time, so the player can slide along walls.
    if (!isWall(player + Vec2(velocity.x, 0))) player.x += velocity.x;
    if (!isWall(player + Vec2(0, velocity.y))) player.y += velocity.y;

    // Collect the coins.
    auto coinCount = 0;
    foreach (i, coin; coins) {
        if (player.distanceTo(coin) < 0.5) isCollected[i] = true;
        coinCount += isCollected[i];
    }

    float[5] depths;
    int[5] order = [0, 1, 2, 3, 4];
    foreach (i, coin; coins) {
        auto offset = coin - player;
        depths[i] = offset.x * forward.x + offset.y * forward.y;
    }
    foreach (i; 0 .. order.length) {
        foreach (j; i + 1 .. order.length) {
            if (depths[order[j]] > depths[order[i]]) {
                auto temp = order[i];
                order[i] = order[j];
                order[j] = temp;
            }
        }
    }

    // Draw the room. One ray is sent for every column of the screen.
    foreach (x; 0 .. canvas.width) {
        auto direction = forward + right * Vec2((x - 160.0) / 240);
        auto cellX = cast(int) player.x;
        auto cellY = cast(int) player.y;
        auto stepX = direction.x < 0 ? -1 : 1;
        auto stepY = direction.y < 0 ? -1 : 1;
        auto deltaX = abs(1 / direction.x);
        auto deltaY = abs(1 / direction.y);
        auto nextX = (direction.x < 0 ? player.x - cellX : cellX + 1 - player.x) * deltaX;
        auto nextY = (direction.y < 0 ? player.y - cellY : cellY + 1 - player.y) * deltaY;
        auto distance = 0.0;
        auto hitSideX = false;
        do {
            hitSideX = nextX < nextY;
            if (hitSideX) {
                distance = nextX;
                nextX += deltaX;
                cellX += stepX;
            } else {
                distance = nextY;
                nextY += deltaY;
                cellY += stepY;
            }
        } while (room[cellY][cellX] != '#');

        // The sky and the floor.
        drawGradient(x, 0, 90, Rgba(24, 16, 56), Rgba(255, 120, 96));
        drawGradient(x, 90, 180, Rgba(72, 32, 88), Rgba(24, 120, 128));

        // The wall.
        auto fog = clamp(distance / 9, 0.0, 1.0);
        auto fogColor = Rgba(120, 56, 104);
        auto topColor = Rgba(255, 80, 168);
        auto bottomColor = Rgba(64, 40, 200);
        if (hitSideX) {
            topColor = Rgba(184, 48, 144);
            bottomColor = Rgba(40, 24, 144);
        }
        auto height = 240 / max(distance, 0.01);
        drawGradient(x, 90 - height * 0.5, 90 + height * 0.5, mixColors(topColor, fogColor, fog), mixColors(bottomColor, fogColor, fog));

        // The coins that are in front of the wall.
        foreach (i; order) {
            auto coin = coins[i];
            auto offset = coin - player;
            auto depth = offset.x * forward.x + offset.y * forward.y;
            if (isCollected[i] || depth <= 0 || depth > distance) continue;
            auto side = offset.x * right.x + offset.y * right.y;
            auto distanceX = x - (160 + 240 * side / depth);
            auto radius = 30 / depth;
            if (abs(distanceX) >= radius) continue;
            auto halfHeight = sqrt(radius * radius - distanceX * distanceX);
            auto centerY = 90 + (50 + 8 * sin(elapsedTime * 4)) / depth;
            drawGradient(x, centerY - halfHeight, centerY + halfHeight, Rgba(255, 248, 176), Rgba(255, 136, 0));
        }
    }
    drawSurface(canvas, Vec2());

    if (coinCount == coins.length) {
        drawText("You got all the coins!", Vec2(8));
    } else {
        drawText("Move with WASD or arrow keys.\nCoins: {}/{}".fmt(coinCount, coins.length), Vec2(8));
    }
    return false;
}

mixin runGame!(ready, update, null);
