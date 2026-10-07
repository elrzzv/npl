(define (append-map f lst)
  (apply append (map f lst)))

(define (remove-one x lst)
  (cond ((null? lst) lst)
        ((equal? (car lst) x) (cdr lst))
        (else (cons (car lst) (remove-one x (cdr lst))))))

(define (all-perms lst)
  (cond ((null? lst) (list '()))
        (else
          (append-map
            (lambda (c)
              (map (lambda (p) (cons c p))
                   (all-perms (remove-one c lst))))
            lst))))

(define (unique-perms lst)
  (let loop ((all (all-perms lst)) (acc '()))
    (cond ((null? all) (reverse acc))
          ((member (car all) acc) (loop (cdr all) acc))
          (else (loop (cdr all) (cons (car all) acc))))))

(define (report s)
  (let* ((ps (unique-perms (string->list s))))
    (display "Вход: \"") (display s) (display "\"") (newline)
    (for-each (lambda (p) (display (list->string p)) (newline)) ps)
    (display "Количество уникальных перестановок: ")
    (display (length ps))
    (newline)
    (newline)))

(report "aabc")
(report "abc")