:- initialization(main, main).
:- dynamic edge/2.

load_graph(File) :-
    retractall(edge(_, _)),
    setup_call_cleanup(
        open(File, read, Stream, [encoding(utf8)]),
        read_edges(Stream),
        close(Stream)
    ).

read_edges(Stream) :-
    read_term(Stream, Term, []),
    (   Term == end_of_file
    ->  true
    ;   Term = edge(A, B), atom(A), atom(B)
    ->  assertz(edge(A, B)),
        read_edges(Stream)
    ;   throw(error(invalid_graph_record, _))
    ).

adjacent(A, B) :- edge(A, B).
adjacent(A, B) :- edge(B, A).

vertices(Vertices) :-
    findall(V, (edge(V, _); edge(_, V)), All),
    sort(All, Vertices).

color_vertices([], _, Assigned, Assigned).
color_vertices([V | Rest], K, Assigned, Coloring) :-
    between(1, K, Color),
    % Среди уже раскрашенных соседей не должно быть такого же цвета.
    \+ (member(Other-Color, Assigned), adjacent(V, Other)),
    color_vertices(Rest, K, [V-Color | Assigned], Coloring).

minimum_coloring(K, Coloring) :-
    % Вершину с петлёй невозможно правильно раскрасить.
    \+ edge(V, V),
    vertices(Vertices),
    length(Vertices, N),
    between(0, N, K),
    color_vertices(Vertices, K, [], Reversed),
    reverse(Reversed, Coloring),
    % Первый найденный ответ использует минимальное число цветов.
    !.

main :-
    % Читаем только данные о рёбрах, не выполняя содержимое файла как код.
    catch(load_graph('graph.txt'), _,
          (format(user_error, 'Cannot read graph.txt: check the file and edge records.~n', []),
           halt(1))),
    (   minimum_coloring(K, Coloring)
    ->  format('Minimum colors: ~d~n', [K]),
        format('Coloring:~n', []),
        forall(member(V-Color, Coloring), format('  ~w: ~d~n', [V, Color]))
    ;   format(user_error, 'No valid coloring.~n', []),
        halt(1)
    ).
