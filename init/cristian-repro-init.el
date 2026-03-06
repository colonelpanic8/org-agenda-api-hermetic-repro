;;; cristian-repro-init.el --- Repro init for org-agenda-api -*- lexical-binding: t; -*-

;;; Commentary:
;; Reproduces a non-container daemon setup similar to the Cristian thread.

;;; Code:

(setq debug-on-error t)

(defun org-repro--add-load-paths-from-env ()
  "Add entries from ORG_AGENDA_API_LOAD_PATH to `load-path'."
  (let ((value (getenv "ORG_AGENDA_API_LOAD_PATH")))
    (unless value
      (error "ORG_AGENDA_API_LOAD_PATH is not set"))
    (let ((separator (if (stringp path-separator)
                         path-separator
                       (char-to-string path-separator))))
      (dolist (path (split-string value (regexp-quote separator) t))
        (add-to-list 'load-path path)))))

(org-repro--add-load-paths-from-env)

(require 'org)
(require 'org-agenda)
(require 'simple-httpd)
(require 'org-window-habit)
(require 'org-agenda-api)

(setq httpd-host "0.0.0.0")
(setq org-agenda-api-port (string-to-number (or (getenv "ORG_REPRO_PORT") "2025")))

(let ((agenda-dir (or (getenv "ORG_REPRO_AGENDA_DIR")
                      (expand-file-name "../fixtures" (file-name-directory load-file-name)))))
  (unless (file-directory-p agenda-dir)
    (error "Agenda directory does not exist: %s" agenda-dir))
  (setq org-agenda-files (directory-files-recursively agenda-dir "\\.org$"))
  (setq org-agenda-api-inbox-file (expand-file-name "inbox.org" agenda-dir)))

(setq org-todo-keywords
      '((sequence "TODO(t)" "NEXT(n)" "|" "DONE(d)")
        (sequence "WAIT(w)" "HOLD(h)" "IDEA(i)" "|" "NOTE(o@/!)" "STOP(s@/!)")
        (sequence "VERIFY(v)" "BUY(b)" "|" "STOCKED(k)")))

(org-window-habit-mode +1)
(global-auto-revert-mode 1)

(message "org-repro: port=%s" org-agenda-api-port)
(message "org-repro: files=%S" org-agenda-files)
(message "org-repro: starting org-agenda-api")

(org-agenda-api-start)

(provide 'cristian-repro-init)
;;; cristian-repro-init.el ends here
