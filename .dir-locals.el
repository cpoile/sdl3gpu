((nil . ((compile-by-os . ((windows-nt . (compile "%build.bat"))
                                    (darwin . (compile "%build.sh"))))
                  (run-cmd-by-os . ((windows-nt . (async-shell-command "remedybg.exe start-debugging"))
                                    (darwin . (compile "%build/prog"))))
                  (custom-run-test-cmd . "%build.sh test")
                  (file-to-compile-cmd . (())))))


