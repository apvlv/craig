// Single pm2 ecosystem for all four apps, run under pm2-runtime as PID 1 so
// the container dies with its processes instead of `sleep infinity`.
module.exports = {
  apps: [
    {
      name: 'craig-bot',
      cwd: '/app/apps/bot',
      script: 'dist/sharding/index.js',
      wait_ready: true,
      kill_timeout: 3000
    },
    {
      name: 'craig-dashboard',
      cwd: '/app/apps/dashboard',
      script: 'npm',
      args: 'start'
    },
    {
      name: 'craig-download',
      cwd: '/app/apps/download',
      script: 'dist/index.js',
      instances: Number(process.env.DOWNLOAD_INSTANCES || 2),
      exec_mode: 'cluster',
      wait_ready: true,
      listen_timeout: 10000,
      kill_timeout: 3000
    },
    {
      name: 'craig-tasks',
      cwd: '/app/apps/tasks',
      script: 'dist/index.js',
      wait_ready: true,
      kill_timeout: 3000
    }
  ]
};
