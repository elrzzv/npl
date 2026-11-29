(use-modules (ice-9 rdelim))

(define (append-map f lst)
  (apply append (map f lst)))

;; Удаляем только одно вхождение выбранного символа.
(define (remove-one x lst)
  (cond ((null? lst) lst)
        ((equal? (car lst) x) (cdr lst))
        (else (cons (car lst) (remove-one x (cdr lst))))))

;; У пустого списка одна перестановка: сам пустой список.
(define (all-perms lst)
  (cond ((null? lst) (list '()))
        (else
          (append-map
            (lambda (c)
              (map (lambda (p) (cons c p))
                   (all-perms (remove-one c lst))))
            lst))))

;; Сохраняем перестановку, только если её ещё нет в результате.
(define (unique-perms lst)
  (let loop ((all (all-perms lst)) (acc '()))
    (cond ((null? all) (reverse acc))
          ((member (car all) acc) (loop (cdr all) acc))
          (else (loop (cdr all) (cons (car all) acc))))))

(define (take-first n lst)
  (if (or (= n 0) (null? lst))
      '()
      (cons (car lst) (take-first (- n 1) (cdr lst)))))

(define (report s)
  (let ((ps (unique-perms (string->list s))))
    (display "Results: ") (display (length ps)) (newline)
    (for-each (lambda (p) (display "  ") (display (list->string p)) (newline))
              (take-first 10 ps))))

;; Убираем завершающий CR при чтении строк в формате Windows.
(define (read-input)
  (let ((s (read-line)))
    (if (and (string? s)
             (> (string-length s) 0)
             (char=? (string-ref s (- (string-length s) 1)) #\return))
        (substring s 0 (- (string-length s) 1))
        s)))

;; Пустая строка или конец ввода завершают работу.
(let loop ()
  (display "Enter: ")
  (force-output)
  (let ((s (read-input)))
    (unless (or (eof-object? s) (string=? s ""))
      (report s)
      (loop))))
