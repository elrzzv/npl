open System
open System.Globalization
open System.IO
open System.Text

type CsvState = Start | Plain | Quoted | Closed

// Разбираем разделители, кавычки, удвоенные кавычки и переносы внутри полей.
let parseCsv (text: string) =
    let records = ResizeArray<string array>()
    let fields = ResizeArray<string>()
    let cell = StringBuilder()
    let mutable state = Start
    let mutable pending = false
    let mutable i = 0
    let csvError message =
        raise (FormatException(sprintf "CSV record %d: %s" (records.Count + 1) message))
    let finishField () =
        fields.Add(cell.ToString())
        cell.Clear() |> ignore
        state <- Start
    let finishRecord () =
        finishField ()
        records.Add(fields.ToArray())
        fields.Clear()
        pending <- false

    while i < text.Length do
        let c = text[i]
        match state, c with
        | Quoted, '"' -> state <- Closed
        | Quoted, _ -> cell.Append(c) |> ignore
        | Closed, '"' ->
            cell.Append('"') |> ignore
            state <- Quoted
        | _, ',' ->
            finishField ()
            pending <- true
        | _, ('\r' | '\n') ->
            finishRecord ()
            if c = '\r' && i + 1 < text.Length && text[i + 1] = '\n' then
                i <- i + 1
        | Start, '"' ->
            state <- Quoted
            pending <- true
        | Closed, _ -> csvError "expected a comma or end of record after a quote."
        | Plain, '"' -> csvError "unexpected quote inside an unquoted field."
        | _, _ ->
            cell.Append(c) |> ignore
            state <- Plain
            pending <- true
        i <- i + 1

    if state = Quoted then csvError "unclosed quoted field."
    if pending then finishRecord ()
    records.ToArray()

let culture = CultureInfo.InvariantCulture
let tryNumber (text: string) =
    match Decimal.TryParse(text, NumberStyles.Float, culture) with
    | true, number -> Some number
    | false, _ -> None

let buildReport (records: string array array) =
    if records.Length < 2 then
        raise (FormatException("CSV must contain a header and at least one data record."))
    let headers = records[0] |> Array.map (fun name -> name.Trim())
    if headers |> Array.exists String.IsNullOrWhiteSpace then
        raise (FormatException("Column names must not be empty."))
    if (headers |> Array.distinct |> Array.length) <> headers.Length then
        raise (FormatException("Column names must be unique."))
    let rows = records[1..]
    rows |> Array.iteri (fun index row ->
        if row.Length <> headers.Length then
            raise (FormatException(sprintf "CSV record %d: expected %d fields, got %d."
                (index + 2) headers.Length row.Length)))

    let formatNumber (value: decimal) = value.ToString("G29", culture)
    let statistics =
        headers
        |> Array.mapi (fun column name ->
            let parsed = rows |> Array.map (fun row -> tryNumber row[column])
            // Если в колонке есть число, остальные значения тоже должны быть числовыми.
            if parsed |> Array.exists Option.isSome then
                let values =
                    parsed |> Array.mapi (fun index value ->
                        match value with
                        | Some number -> number
                        | None -> raise (FormatException(sprintf
                            "CSV record %d, column '%s': expected a number." (index + 2) name)))
                let total = Array.sum values
                Some [| name; string values.Length; formatNumber total;
                        formatNumber (total / decimal values.Length);
                        formatNumber (Array.min values); formatNumber (Array.max values) |]
            else None)
        |> Array.choose id
    if statistics.Length = 0 then
        raise (FormatException("No numeric columns found."))

    let table = Array.append [| [| "Column"; "Rows"; "Sum"; "Mean"; "Min"; "Max" |] |] statistics
    let widths = Array.init 6 (fun column -> table |> Array.map (fun row -> row[column].Length) |> Array.max)
    let lines = table |> Array.map (fun row ->
        row |> Array.mapi (fun column value -> value.PadRight(widths[column])) |> String.concat "  ")
    let body = String.concat Environment.NewLine (Array.append [| sprintf "Data rows: %d" rows.Length |] lines)
    body + Environment.NewLine

let args = fsi.CommandLineArgs |> Array.skip 1
if args.Length < 1 || args.Length > 2 then
    eprintfn "Usage: dotnet fsi --exec main.fsx <input.csv> [report.txt]"
    exit 1

let input = args[0]
let output = if args.Length = 2 then args[1] else "report.txt"
try
    if String.Equals(Path.GetFullPath(input), Path.GetFullPath(output), StringComparison.OrdinalIgnoreCase) then
        raise (FormatException("Input CSV and output report must be different files."))
    let report = File.ReadAllText(input, UTF8Encoding(false, true)) |> parseCsv |> buildReport
    File.WriteAllText(output, report, UTF8Encoding(false))
    printf "%s" report
    printfn "Saved: %s" output
with error ->
    let message =
        match error with
        | :? FormatException -> error.Message
        | :? FileNotFoundException -> sprintf "Input file not found: %s" input
        | :? DirectoryNotFoundException -> "Input file or output directory does not exist."
        | :? UnauthorizedAccessException -> "File access denied."
        | :? DecoderFallbackException -> "Input must be valid UTF-8 text."
        | :? OverflowException -> "Numeric values exceed the decimal range."
        | :? IOException -> "Could not read the CSV or write the report."
        | _ -> error.Message
    eprintfn "Error: %s" message
    exit 1
