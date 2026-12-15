import std.conv : ConvException, to;
import std.file : write;
import std.format : format;
import std.stdio : File, stderr, stdout;
import std.string : indexOf, strip;

struct Parameter
{
    string name;
    bool numeric;
    string fallback; // Пустое значение означает обязательный параметр.
}

immutable parameters = [
    Parameter("host", false, ""),
    Parameter("port", true, ""),
    Parameter("timeout", true, "30"),
    Parameter("mode", false, `"normal"`)
];

bool validValue(string value, bool numeric)
{
    if (!numeric)
        return value.length > 2 && value[0] == '"' && value[$ - 1] == '"'
            && value[1 .. $ - 1].indexOf('"') == -1;

    try
    {
        to!int(value);
        return true;
    }
    catch (ConvException)
    {
        return false;
    }
}

string makeReport(File input)
{
    string[string] values;
    string[] errors;
    size_t lineNumber;

    foreach (line; input.byLineCopy())
    {
        ++lineNumber;
        auto text = line.strip();
        if (text.length == 0 || text[0] == '#')
            continue;

        // Знак равенства внутри значения сохраняется.
        auto separator = text.indexOf('=');
        if (separator < 0 || text[0 .. separator].strip().length == 0)
        {
            errors ~= format("Line %s: expected key = value", lineNumber);
            continue;
        }

        auto key = text[0 .. separator].strip();
        auto value = text[separator + 1 .. $].strip();
        if (key in values)
            errors ~= format("Line %s: duplicate key %s", lineNumber, key);
        else
            values[key] = value;
    }

    string report = "Parameters:\n";
    foreach (param; parameters)
    {
        auto key = param.name;
        report ~= key ~ " = ";
        if (key in values)
        {
            auto value = values[key];
            report ~= value ~ "\n";
            if (!validValue(value, param.numeric))
                errors ~= key ~ (param.numeric ? ": expected integer" : ": expected non-empty quoted string");
            values.remove(key);
        }
        else if (param.fallback.length)
            report ~= param.fallback ~ " (default)\n";
        else
        {
            report ~= "(missing)\n";
            errors ~= key ~ ": required key missing";
        }
    }

    // После проверки в словаре остались только неизвестные ключи.
    foreach (key; values.keys)
        errors ~= "Unknown key: " ~ key;

    report ~= format("Errors: %s\n", errors.length);
    foreach (message; errors)
        report ~= "- " ~ message ~ "\n";
    return report;
}

int main()
{
    try
    {
        auto report = makeReport(File("config.txt", "r"));
        stdout.write(report);
        write("report.txt", report);
        return 0;
    }
    catch (Exception)
    {
        stderr.writeln("File error: check config.txt and write access to report.txt.");
        return 1;
    }
}
