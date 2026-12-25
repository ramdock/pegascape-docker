#!/bin/bash
# Health check script for Pegascape container

# Check if the web interface is responding (uses Node, the image has no curl)
exec node -e '
const fail = (msg) => { console.log("✗ " + msg); process.exit(1); };
require("http")
    .get("http://127.0.0.1:80/", { timeout: 5000 }, (res) => {
        if (res.statusCode !== 200) fail("Web interface returned HTTP " + res.statusCode);
        console.log("✓ Web interface is healthy (HTTP 200)");
        process.exit(0);
    })
    .on("timeout", () => fail("Web interface timed out"))
    .on("error", () => fail("Web interface is not responding"));
'
