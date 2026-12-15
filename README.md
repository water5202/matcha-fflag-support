```lua
_G.luau_getfflag(name, type)
_G.luau_setfflag(name, type: "boolean"?, "int"?, "double"?, "string"?, value)
```
use the ones provided in the offsets, note to use this in autoexec you must have task.wait(1.5) after the loadstring (matcha doesn't yield execution when using task.wait() in a loadstring
