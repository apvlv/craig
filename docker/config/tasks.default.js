// Runtime config for apps/tasks. Copied to apps/tasks/config/default.js by the
// entrypoint, so `./_default.js` resolves to the upstream defaults next to it.
const config = require('./_default.js');

const env = process.env;

config.redis = {
  host: env.REDIS_HOST || 'localhost',
  port: Number(env.REDIS_PORT || 6379),
  keyPrefix: 'craig:'
};

config.drive = {
  clientId: env.GOOGLE_CLIENT_ID || '',
  clientSecret: env.GOOGLE_CLIENT_SECRET || ''
};

config.microsoft = {
  clientId: env.MICROSOFT_CLIENT_ID || '',
  clientSecret: env.MICROSOFT_CLIENT_SECRET || '',
  redirect: env.APP_URI ? `${env.APP_URI}/api/microsoft` : ''
};

config.dropbox = {
  clientId: env.DROPBOX_CLIENT_ID || '',
  clientSecret: env.DROPBOX_CLIENT_SECRET || '',
  folderName: 'CraigChat'
};

config.timezone = env.TZ || 'Etc/UTC';
config.loggerLevel = env.LOG_LEVEL || 'info';

// No Patreon campaign on a self-hosted instance.
config.tasks.ignore = ['refreshPatrons'];

module.exports = config;
