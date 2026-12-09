const express = require('express');
const auth = require('./auth');
const router = express.Router();

router.use(auth.csrf);
router.use(auth.router, require('./cart').router, require('./orders').router, require('./catalog'),
    require('./vouchers').router, require('./reports'));

module.exports = router;
