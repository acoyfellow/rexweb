// Runs rexweb-pane under the name "browser". Rex names a pane, and picks its
// icon, after the program running in it, and it ignores titles that a shell
// sets. Run as bash, a browser pane showed as "bash" with a shell icon and
// never took the page's title. This program stays in front, runs the script
// as its child, passes signals on, and exits with the script's status.
#include <libgen.h>
#include <mach-o/dyld.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

static pid_t child;

static void forward(int sig) {
  if (child > 0) kill(child, sig);
}

int main(int argc, char **argv) {
  char self[4096];
  uint32_t size = sizeof self;
  if (_NSGetExecutablePath(self, &size) != 0) return 1;
  char script[4200];
  snprintf(script, sizeof script, "%s/rexweb-pane", dirname(self));

  char **args = calloc(argc + 2, sizeof *args);
  if (!args) return 1;
  args[0] = "bash";
  args[1] = script;
  for (int i = 1; i < argc; i++) args[i + 1] = argv[i];

  setenv("REXWEB_PANE_CHILD", "1", 1);
  child = fork();
  if (child < 0) return 1;
  if (child == 0) {
    execv("/bin/bash", args);
    _exit(127);
  }

  struct sigaction sa = {0};
  sa.sa_handler = forward;
  int sigs[] = {SIGHUP, SIGINT, SIGTERM, SIGQUIT};
  for (size_t i = 0; i < sizeof sigs / sizeof *sigs; i++) sigaction(sigs[i], &sa, NULL);

  int status;
  while (waitpid(child, &status, 0) < 0) {}
  if (WIFEXITED(status)) return WEXITSTATUS(status);
  return 128 + WTERMSIG(status);
}
