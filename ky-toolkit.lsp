;;; ky-toolkit.lsp —— 中望机械 CAD 2026 KY 工具包入口（UTF-8 BOM）
;;; install.ps1 把本文件登记到 CAD「启动组」，每张图纸打开时加载一次；
;;; 工具包目录记在 HKCU\Software\KYToolkit 的 Root 值里，也由 install.ps1 写入。
;;; 所有命令都以 KY 开头，不覆盖 CAD 原生命令和别名。

(vl-load-com)

;; 加载顺序有依赖：dimcore 提供 font / dimline 共用的标注 XDATA 工具。
(setq ky:modules '("dimcore" "frame" "tkblock" "font" "dimline" "symbols" "proccalc"))
(setq ky:commands "KYTK / KYBTK、KYTKE / KYBKE、KYZF / KYZFD、KYBZ / KYBZD、KYFH、KYJSQ / KYJSQP / KYJSQN")

(defun ky:version (/ f line pos v)
  (if (setq f (open (strcat ky:root "/version.json") "r"))
    (progn
      (while (and (not v) (setq line (read-line f)))
        (if (setq pos (vl-string-search "\"version\"" line))
          (setq v (vl-string-trim " \t\",:" (substr line (+ pos 11))))))
      (close f)))
  (if v v "未知"))

(cond
  ((not (wcmatch (getvar "VERNUM") "26.*"))
   (princ "\nKY 工具包只适用于中望机械 CAD 2026，本次未加载。"))
  ((not (setq ky:root (vl-registry-read "HKEY_CURRENT_USER\\Software\\KYToolkit" "Root")))
   (princ "\nKY 工具包未登记安装目录，请运行工具包里的「一键安装.cmd」。"))
  (T
   (foreach m ky:modules (load (strcat ky:root "/modules/" m ".lsp")))
   (defun c:KYKITCHECK ()
     (princ (strcat "\nKY 工具包 " (ky:version) "，目录：" ky:root))
     (princ (strcat "\n命令：" ky:commands))
     (princ))
   (princ (strcat "\nKY 工具包 " (ky:version) " 已加载，输入 KYKITCHECK 查看命令。"))))
(princ)
