/// A Parin script interpreter.

import stdio = std.stdio;
import parin.joka;
import parin.joka.game;

RinState rinState;

enum helpMsg = `
Usage
 rin [options] script
 rin [options] -e expression
Options
 -d  Executes in debug mode.
 -l  Executes in linear mode.
 -e  Executes a single expression.
`[1 .. $ - 1];

struct RinState {
    IStr scriptPath;
    Story story;
    bool executeMode;

    IStr toStr(IStr f = __FILE__, Sz l = __LINE__) {
        return fmt("{}, {}", f, l);
    }
}

IStr prepareErrorMsg(Fault fault) {
    switch (fault) with (Fault) {
        case overflow: return "Label is too long.";
        case invalid: return "Invalid character at the beginning of the line.";
        default: return "WTF!";
    }
}

IStr updateErrorMsg(Fault fault) {
    switch (fault) with (Fault) {
        case assertion: return "Assertion failed.";
        case invalid: return "Invalid value, operator or symbol at token position {}.".fmt(rinState.story.faultTokenPosition);
        case overflow: return "A value is too long at token position {}.".fmt(rinState.story.faultTokenPosition);
        default: return "WTF!";
    }
}

void printScriptError(Sz index, IStr text) {
    printf("ERROR({}:{}): {}{}", rinState.scriptPath, index, text, eol);
}

Fault prepareStory() {
    if (auto fault = rinState.story.prepare()) {
        printScriptError(rinState.story.faultPrepareIndex + 1, prepareErrorMsg(fault));
        return fault;
    }
    return Fault.none;
}

Fault readMenuOption(ref Sz option) {
    auto options = rinState.story.menu;
    foreach (i, item; options) printf("{} | {}{}", i + 1, item, eol);
    while (true) {
        stdio.write(">>> ");
        auto line = stdio.readln().trim();
        auto number = line.toUnsigned();
        if (!number.isNone && number.xx >= 1 && number.xx <= options.length) {
            option = cast(Sz) (number.xx - 1);
            return Fault.none;
        }
        printf("Pick a number from 1 to {}.{}", options.length, eol);
    }
    println("\nNo option was picked.");
    return Fault.cannotRead;
}

Fault updateStory() {
    auto fault = Fault.none;
    if (rinState.story.hasText) println(rinState.story.text);
    if (rinState.story.hasMenu) {
        auto option = Sz.init;
        if (auto readFault = readMenuOption(option)) return readFault;
        fault = rinState.story.select(option);
    } else {
        fault = rinState.story.update();
    }
    if (fault) printScriptError(rinState.story.lineIndex + 1, updateErrorMsg(fault));
    return fault;
}

/// Basic print function that can be used with types that have an `EchonFunc` field.
/// Works like the `echo -n` command in POS*X compliant shells.
@safe nothrow @nogc
void echon(IStr[] text...) {
    foreach (part; text) basicPrint(part);
}

/// Basic print function that can be used with types that have an `EchonFunc` field.
/// Works like the `echo` command in POS*X compliant shells.
@safe nothrow @nogc
void echo(IStr[] text...) {
    echon(text);
    echon(eol);
}

int rinMain(string[] args) {
    if (args.length == 1) {
        println(helpMsg);
        return 0;
    }
    rinState.story.echonFunc = &echon;
    auto executeIndex = 0LU;
    foreach (i, arg; args) {
        switch (arg) {
            case "-d": rinState.story.debugMode = true; break;
            case "-l": rinState.story.linearMode = true; break;
            case "-e": rinState.executeMode = true; executeIndex = i; break;
            default: break;
        }
    }
    if (rinState.executeMode) {
        List!char expression;
        foreach (arg; args[executeIndex + 1 .. $]) {
            expression.append(arg);
            expression.append(' ');
        }
        if (auto fault = rinState.story.execute(expression[])) {
            println(updateErrorMsg(fault));
            return 1;
        }
    } else {
        rinState.scriptPath = args[$ - 1];
        if (auto fault = readTextIntoBuffer(rinState.scriptPath, rinState.story.script)) {
            switch (fault) with (Fault) {
                case cannotOpen: printf("Can't open `{}`.{}", rinState.scriptPath, eol); break;
                case cannotRead: printf("Can't read `{}`.{}", rinState.scriptPath, eol); break;
                default: break;
            }
            return 1;
        }
        if (prepareStory()) return 1;
        if (updateStory()) return 1;
        while (rinState.story.lineIndex != rinState.story.lineCount) {
            if (updateStory()) return 1;
        }
    }
    return 0;
}

int main(string[] args) {
    return rinMain(args);
}
