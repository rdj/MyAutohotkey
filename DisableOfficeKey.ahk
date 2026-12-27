;; Forward Hyper shortcuts as Ctrl+Alt+Shift combinations without Win.
;; Pressing Hyper alone can still open Office or its website.
;;
;; To fix this, from an Administrator window:
;;    REG ADD HKCU\Software\Classes\ms-officeapp\Shell\Open\Command /t REG_SZ /d rundll32

#^!+W:: Send("^!+W")
#^!+T:: Send("^!+T")
#^!+Y:: Send("^!+Y")
#^!+O:: Send("^!+O")
#^!+P:: Send("^!+P")
#^!+D:: Send("^!+D")
#^!+L:: Send("^!+L")
#^!+X:: Send("^!+X")
#^!+N:: Send("^!+N")
#^!+Space:: Send("^!+Space")
