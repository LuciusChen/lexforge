;;; lexforge-test.el --- Rebuilding a vocabulary -*- lexical-binding: t; -*-

(require 'ert)
(require 'ert-x)
(require 'lexforge)

(ert-deftest lexforge-rebuilding-after-capture-keeps-the-reviewed-card ()
  (ert-with-temp-directory root
    (let ((lexforge-words-directory root)
          (lexforge-db-file (expand-file-name "lexforge.db" root))
          (lexforge-db--connection nil)
          (lexforge-db--migrated nil)
          (lexforge-learn--buffer (generate-new-buffer-name "*Learn*"))
          (lexforge-list--buffer (generate-new-buffer-name "*Vocabulary*"))
          (reading (generate-new-buffer "Lexforge reading"))
          (kill-ring nil)
          (kill-ring-yank-pointer nil)
          (interprogram-cut-function nil)
          (interprogram-paste-function nil))
      (unwind-protect
          (save-window-excursion
            (switch-to-buffer reading)
            (local-set-key (kbd "C-c v") 'lexforge-command-map)
            ;; Capture snow, build, reveal the answer and rate it Good.
            (execute-kbd-macro (kbd "s n o w C-c v c C-c v b"))
            (execute-kbd-macro (kbd "C-c v l A l l RET SPC 3 q y"))
            (switch-to-buffer reading)
            (execute-kbd-macro (kbd "SPC r a i n C-c v c C-c v b"))
            (lexforge-db-close)

            ;; Open snow from the list and copy its subtree, including VOCAB_ID.
            (execute-kbd-macro (kbd "C-c v G A l l RET"))
            (should (search-forward "snow" nil t))
            (execute-kbd-macro (kbd "o"))
            (should (looking-at "\\* snow$"))
            (execute-kbd-macro (kbd "C-c C-x M-w C-c C-x C-y C-e f l a k e C-x C-s"))
            (switch-to-buffer reading)
            (should-error (execute-kbd-macro (kbd "C-c v b")))
            (lexforge-db-close)

            (execute-kbd-macro (kbd "C-c v G A l l RET"))
            (should (search-forward "rain" nil t))
            (should (search-forward "snow" nil t))
            (should (equal (sqlite-select lexforge-db--connection
                             "SELECT word, reps, count(r.id) FROM words w
                              LEFT JOIN review_logs r ON w.id = r.word_id
                              GROUP BY w.id ORDER BY word")
                           '(("rain" 0 0) ("snow" 1 1)))))
        (dolist (buf (list reading lexforge-learn--buffer lexforge-list--buffer
                           (find-buffer-visiting (expand-file-name "default.org" root))))
          (when (and buf (get-buffer buf)) (kill-buffer buf)))
        (lexforge-db-close)))))
