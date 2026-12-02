function(romtools_add_bridge)
    include("${ROMTOOLS_BRIDGE_SOURCE}/Bridge.cmake")
endfunction()

# The upstream libraries must be declared before adding the bridge.
cmake_language(DEFER CALL romtools_add_bridge)
