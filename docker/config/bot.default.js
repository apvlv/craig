// Runtime config for apps/bot. Copied to apps/bot/config/default.js by the
// entrypoint, so `./_default.js` resolves to the upstream defaults next to it.
const config = require('./_default.js');

const env = process.env;
const downloadBase = new URL(env.API_HOMEPAGE || 'http://localhost:5029/');
const appUri = env.APP_URI || 'http://localhost:3000';

config.redis = {
  host: env.REDIS_HOST || 'localhost',
  port: Number(env.REDIS_PORT || 6379),
  keyPrefix: 'craig:'
};

config.sharding.shardCount = Number(env.SHARD_COUNT || 1);

config.dexare.token = env.DISCORD_BOT_TOKEN;
config.dexare.applicationID = env.DISCORD_APP_ID;
config.dexare.logger.level = env.LOG_LEVEL || 'info';

config.dexare.craig.downloadProtocol = downloadBase.protocol.replace(':', '');
config.dexare.craig.downloadDomain = downloadBase.host;
config.dexare.craig.homepage = appUri;
config.dexare.craig.dashboardURL = appUri;

// The ennuizel webapp shard server is not part of this deployment.
config.dexare.craig.webapp.on = false;

module.exports = config;
