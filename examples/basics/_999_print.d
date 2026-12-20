/// This file is used for testing if IES is working.

import parin;

void ready() {
    lockResolution(320, 180);
}

bool update(float dt) {
    auto buffer = FStr!256();
    auto i = 0;

    i++;
    printf(i"Time $(i): $(elapsedTime)\n");
    print(i"Time $(i): $(elapsedTime)\n");
    printfln(i"Time $(i): $(elapsedTime)");
    println(i"Time $(i): $(elapsedTime)");
    println();

    i++;
    sprintf(buffer, i"Time $(i): $(elapsedTime)\n");
    println(buffer);

    i++;
    drawText(i"Time $(i): $(elapsedTime)", resolution * 0.5);
    drawText(engineFont, i"Time $(i): $(elapsedTime)", resolution * 0.5 + Vec2(0, 32));

    i++;
    fmt(i"Time $(i): $(elapsedTime)");
    fmtIntoBuffer(buffer[], i"Time $(i): $(elapsedTime)");
    fmtIntoList(buffer, false,  i"Time $(i): $(elapsedTime)");

    return false;
}

mixin runGame!(ready, update, null);
