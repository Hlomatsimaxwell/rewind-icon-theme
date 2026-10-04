#!/bin/bash

awk -F'[: ,"]+' '
    /^[[:space:]]+[a-z]+: \{/ { 
        color_name = $2 
    }
    /#[0-9a-fA-F]{6}/ { 
        if (color_name != "") {
            print color_name "-" $2 " " $3
        }
    }
' color.tsx
