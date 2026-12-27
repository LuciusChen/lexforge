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
          (lexforge-learn--buffer (generate-new-buffer-name "*Lexforge test*")))
      (unwind-protect
          (save-window-excursion
            (with-temp-buffer (insert "snow") (lexforge-capture))
            (lexforge-build)
            (lexforge-learn "default")
            (lexforge-learn-show-answer)
            (lexforge-learn-rate-good)
            (with-temp-buffer (insert "rain") (lexforge-capture))
            (lexforge-build)
            ;; Copying a word in Org also copies its VOCAB_ID.  A failed
            ;; rebuild must leave both cards and the earlier review intact.
            (lexforge-open-group "default")
            (goto-char (point-min))
            (re-search-forward "^\\* snow$")
            (beginning-of-line)
            (org-copy-subtree)
            (org-paste-subtree)
            (org-edit-headline "snowflake")
            (save-buffer)
            (kill-buffer)
            (should-error (lexforge-build))
            (lexforge-db-close)
            (should (equal (sqlite-select (lexforge-db--ensure-connection)
                             "SELECT word, reps, count(r.id) FROM words w
                              LEFT JOIN review_logs r ON w.id = r.word_id
                              GROUP BY w.id ORDER BY word")
                           '(("rain" 0 0) ("snow" 1 1)))))
        (when (get-buffer lexforge-learn--buffer) (kill-buffer lexforge-learn--buffer))
        (lexforge-db-close)))))
