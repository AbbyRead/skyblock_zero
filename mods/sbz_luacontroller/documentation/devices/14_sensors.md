# Sensors
Some sensors support luacomm interaction, they will be documented here.

## Delayer
Send a number and it will set that as the delayer time.

## Item Sensor
```lua
luacomm_send(links.item_sensor, {
    direction = "Up", -- Up/Down/North/South/West/East, with the first letter having to be capitalized
    item = "sbz_resources:matter_blob 45",
})
```

## Light sensor
```lua
luacomm_send(links.light_sensor, {
    light_level = 4,
    operation = "=" -- can be "<", ">", "=", "<=", ">="
})
```

## Node Sensor
Send it a string to set the node type.
