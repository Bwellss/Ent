#include "zsign_bridge.h"

#include <cstdio>
#include <fcntl.h>
#include <unistd.h>

int zsign_cli_main(int argc, char* argv[]);

int zsign_run(int argc, char **argv, const char *log_path)
{
	fflush(stdout);
	fflush(stderr);

	int savedOut = dup(STDOUT_FILENO);
	int savedErr = dup(STDERR_FILENO);
	bool redirected = false;

	if (log_path != NULL && savedOut >= 0 && savedErr >= 0) {
		int fd = open(log_path, O_WRONLY | O_CREAT | O_TRUNC, 0600);
		if (fd >= 0) {
			dup2(fd, STDOUT_FILENO);
			dup2(fd, STDERR_FILENO);
			close(fd);
			redirected = true;
		}
	}

	/* getopt_long keeps global state; reset it so repeated calls parse. */
#ifdef __APPLE__
	optind = 1;
	optreset = 1;
#else
	optind = 0;
#endif

	int rc = zsign_cli_main(argc, argv);

	fflush(stdout);
	fflush(stderr);
	if (redirected) {
		dup2(savedOut, STDOUT_FILENO);
		dup2(savedErr, STDERR_FILENO);
	}
	if (savedOut >= 0) close(savedOut);
	if (savedErr >= 0) close(savedErr);
	return rc;
}
