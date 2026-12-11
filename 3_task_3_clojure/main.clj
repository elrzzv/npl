(require '[clojure.java.io :as io]
         '[clojure.string :as str])
(import '[java.nio.file Files Path LinkOption FileVisitOption OpenOption]
        '[java.nio.charset StandardCharsets MalformedInputException]
        '[java.io Writer]
        '[java.time Instant])

(defn txt-files [root]
  ;; Обход не следует по символическим ссылкам; список получаем до закрытия потока.
  (with-open [paths (Files/walk root (make-array FileVisitOption 0))]
    (->> (.iterator paths)
         iterator-seq
         (filter #(and (Files/isRegularFile % (into-array LinkOption [LinkOption/NOFOLLOW_LINKS]))
                       (str/ends-with? (str/lower-case (str (.getFileName ^Path %))) ".txt")))
         (sort-by str)
         vec)))

(defn count-matches [^String text ^String search]
  ;; Считаем неперекрывающиеся вхождения в исходном тексте.
  (loop [start 0 total 0]
    (let [index (.indexOf text search start)]
      (if (neg? index)
        total
        (recur (+ index (.length search)) (inc total))))))

(defn log! [^Writer writer status path count]
  (.write writer (str (Instant/now) "\t" status "\t" path "\t" count "\n"))
  (.flush writer))

(defn process-file [root path search replacement writer]
  (let [name (str (.relativize ^Path root path))]
    (try
      (let [text (Files/readString path StandardCharsets/UTF_8)
            count (count-matches text search)
            updated (str/replace text search replacement)
            changed (not= text updated)]
        (when changed
          (Files/writeString path updated StandardCharsets/UTF_8 (make-array OpenOption 0)))
        (log! writer "OK" name count)
        {:changed (if changed 1 0) :replacements count :errors 0})
      (catch Exception error
        (let [reason (if (instance? MalformedInputException error) "invalid UTF-8" "file I/O error")]
          (log! writer (str "ERROR: " reason) name 0)
          (binding [*out* *err*] (println "Error processing:" name "-" reason)))
        {:changed 0 :replacements 0 :errors 1}))))

(defn run [args]
  (when-not (= 3 (count args))
    (throw (ex-info "Usage: clojure -M main.clj <directory> <search> <replacement>" {})))
  (let [[directory search replacement] args
        root (-> directory io/file .toPath .toAbsolutePath .normalize)]
    (when (empty? search)
      (throw (ex-info "Search string must not be empty." {})))
    (when-not (Files/isDirectory root (make-array LinkOption 0))
      (throw (ex-info "Directory not found." {})))
    (let [files (txt-files root)
          totals (with-open [writer (io/writer "changes.log" :encoding "UTF-8" :append true)]
                   (reduce (fn [stats path]
                             (merge-with + stats (process-file root path search replacement writer)))
                           {:changed 0 :replacements 0 :errors 0}
                           files))]
      (println (str "Files: " (count files) ", changed: " (:changed totals)
                    ", replacements: " (:replacements totals) ", errors: " (:errors totals)))
      (println "Log: changes.log")
      (when (pos? (:errors totals)) (System/exit 1)))))

(try
  (run *command-line-args*)
  (catch Exception error
    (binding [*out* *err*] (println "Error:" (.getMessage error)))
    (System/exit 1)))
