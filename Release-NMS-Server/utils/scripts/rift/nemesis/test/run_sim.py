import os, sys, lupa.lua51 as l
L = l.LuaRuntime()
f = L.eval('function(p) local f, e = loadfile(p) if not f then error(e) end return f() end')
f(sys.argv[1])
