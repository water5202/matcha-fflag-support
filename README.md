```lua
_G.luau_getfflag(name, type)
_G.luau_setfflag(name, type: "boolean"?, "int"?, "double"?, "string"?, value)
```
Use the ones provided in the offsets, note to use this in autoexec you must have ```task.wait(2) or wait(2)``` after the loadstring (matcha doesn't yield execution when using task.wait() in a loadstring.</br>
To override offsets add ```_G.custom_offsets = "https://mycustomoffsetswebsite.lol"``` before the loadstring executes, it is case specific so make sure it's always **custom_offsets**
