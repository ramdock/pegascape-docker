// Node 24 removed repl.rli, which pegascape's repl.history dependency still uses.
const { REPLServer } = require('repl');

Object.defineProperty(REPLServer.prototype, 'rli', {
    configurable: true,
    get() {
        return this;
    },
});
