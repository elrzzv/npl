# OCaml: обход двоичного дерева поиска

Из 100000 случайных чисел строится небалансированное BST. Дерево обходится
in-order двумя способами: рекурсивно и итеративно с явным стеком (модуль
`Stack`). Результаты обходов сравниваются между собой и проверяются на
сортировку, замеряется среднее время (50 прогонов).

## Запуск

```powershell
$env:OCAMLLIB = "C:\ghcup\msys64\ucrt64\lib\ocaml"
$env:PATH = "C:\ghcup\msys64\ucrt64\bin;" + $env:PATH
& C:\ghcup\msys64\ucrt64\bin\ocamlopt.exe -I +unix unix.cmxa -o main.exe Main.ml
.\main.exe
```