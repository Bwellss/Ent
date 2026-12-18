#ifndef ZSIGN_BRIDGE_H
#define ZSIGN_BRIDGE_H

#ifdef __cplusplus
extern "C" {
#endif

/* Runs zsign's CLI entry point in-process. stdout/stderr go to log_path
 * (may be NULL to leave them alone). Returns zsign's exit code: 0 = OK. */
int zsign_run(int argc, char **argv, const char *log_path);

#ifdef __cplusplus
}
#endif

#endif
