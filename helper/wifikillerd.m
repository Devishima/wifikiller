#include <Foundation/Foundation.h>
#include <spawn.h>
#include <sys/wait.h>

extern char **environ;

static int runProcess(NSString *path, NSArray<NSString *> *args, NSMutableString *output) {
    NSMutableArray *argvNS = [NSMutableArray arrayWithObject:path];
    [argvNS addObjectsFromArray:args];

    int argc = (int)argvNS.count;
    char **argv = calloc(argc + 1, sizeof(char *));
    for (int i = 0; i < argc; i++) {
        argv[i] = strdup([argvNS[i] UTF8String]);
    }
    argv[argc] = NULL;

    int pipefd[2];
    pipe(pipefd);

    posix_spawn_file_actions_t actions;
    posix_spawn_file_actions_init(&actions);
    posix_spawn_file_actions_adddup2(&actions, pipefd[1], STDOUT_FILENO);
    posix_spawn_file_actions_adddup2(&actions, pipefd[1], STDERR_FILENO);

    pid_t pid;
    int rc = posix_spawn(&pid, [path UTF8String], &actions, NULL, argv, environ);
    posix_spawn_file_actions_destroy(&actions);
    close(pipefd[1]);

    if (rc != 0) {
        for (int i = 0; i < argc; i++) free(argv[i]);
        free(argv);
        close(pipefd[0]);
        return rc;
    }

    char buf[4096];
    ssize_t n;
    while ((n = read(pipefd[0], buf, sizeof(buf))) > 0) {
        [output appendString:[[NSString alloc] initWithBytes:buf length:n encoding:NSUTF8StringEncoding]];
    }
    close(pipefd[0]);

    int status = 0;
    waitpid(pid, &status, 0);

    for (int i = 0; i < argc; i++) free(argv[i]);
    free(argv);

    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

int main(void) {
    @autoreleasepool {
        NSString *base = @"/var/mobile/Library/Preferences";
        NSString *flagPath = [base stringByAppendingPathComponent:@"com.you.wifikiller.flag"];
        NSString *cmdPath = [base stringByAppendingPathComponent:@"com.you.wifikiller.commands"];
        NSString *resultPath = [base stringByAppendingPathComponent:@"com.you.wifikiller.result"];

        if (![[NSFileManager defaultManager] fileExistsAtPath:resultPath]) {
            [@"alive" writeToFile:resultPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
        }

        while (1) {
            @autoreleasepool {
                NSString *flag = [NSString stringWithContentsOfFile:flagPath encoding:NSUTF8StringEncoding error:nil];
                flag = [flag stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

                if (flag.length > 0) {
                    [[NSFileManager defaultManager] removeItemAtPath:flagPath error:nil];

                    NSDictionary *cmds = [NSDictionary dictionaryWithContentsOfFile:cmdPath];
                    NSArray *args = cmds[flag];

                    if ([args isKindOfClass:[NSArray class]] && args.count > 0) {
                        NSString *exe = args[0];
                        NSArray *rest = [args subarrayWithRange:NSMakeRange(1, args.count - 1)];
                        NSMutableString *output = [NSMutableString string];
                        int rc = runProcess(exe, rest, output);

                        NSString *status = (rc == 0) ? @"alive" : @"dead";
                        [status writeToFile:resultPath atomically:YES encoding:NSUTF8StringEncoding error:nil];

                        NSString *logPath = [base stringByAppendingPathComponent:@"com.you.wifikillerd.log"];
                        NSString *log = [NSString stringWithFormat:@"cmd=%@ rc=%d out=%@\n", flag, rc, output];
                        [log writeToFile:logPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
                    } else {
                        [@"error" writeToFile:resultPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
                    }
                }
            }
            usleep(300 * 1000);
        }
    }
    return 0;
}