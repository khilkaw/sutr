# apps/worker (not built yet)

Optional long-running NestJS worker on Railway (ADR 014). Create it only when a job outgrows Vercel
function limits: malware scanning with ClamAV, large catalogue imports or heavy image work. It will
reuse the API's modules and consume the same pgmq queues (ADR 005).
