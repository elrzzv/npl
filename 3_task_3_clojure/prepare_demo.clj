(require '[clojure.java.io :as io])

;; Восстанавливаем только файлы учебного примера в игнорируемой папке.
(doseq [[path text] [["target/demo/first.txt" "old book\nan old note\nunchanged\n"]
                     ["target/demo/nested/second.txt" "old old\nOld stays\n"]
                     ["target/demo/nested/third.txt" "nothing to replace\n"]
                     ["target/demo/other.csv" "old\n"]]]
  (io/make-parents path)
  (spit path text :encoding "UTF-8"))
(println "Demo ready: target/demo")
