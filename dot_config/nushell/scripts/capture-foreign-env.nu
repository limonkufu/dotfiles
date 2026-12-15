# Returns a record of changed env variables after running a non-nushell script's
# contents (passed via stdin), e.g. a bash script you want to "source", while
# also supporting script arguments.
export def --env main [
  --shell (-s): string = /bin/sh
  # The shell to run the script in (must support -c plus basic POSIX utilities)
  --arguments (-a): list<string> = []
  # Additional command line arguments to pass to the foreign shell itself

  --script-args (-z): list<string> = []
  # Arguments to pass to the sourced/eval'd script (positional parameters)
] {
  let script_contents = $in

  # We pass script args to the shell via "$@" by invoking:
  #   sh -c '... eval "$SCRIPT_TO_SOURCE" "$@" ...' sh <script-args...>
  # In POSIX sh, $0 is set from the first arg after the -c string; we set it
  # to "sh" and then append your script args.
  let env_out = with-env { SCRIPT_TO_SOURCE: $script_contents } {
    ^$shell ...$arguments -c `
      env
      echo '<ENV_CAPTURE_EVAL_FENCE>'
      eval "$SCRIPT_TO_SOURCE" "$@"
      echo '<ENV_CAPTURE_EVAL_FENCE>'
      env -0 -u _ -u _AST_FEATURES -u SHLVL
    ` sh ...$script_args
  }
  | split row '<ENV_CAPTURE_EVAL_FENCE>'
  | {
      before: ($in | first | str trim | lines)
      after: ($in | last | str trim | split row (char --integer 0))
    }

  # Unfortunate Assumption:
  # No changed env var contains newlines (not cleanly parseable)
  $env_out.after
  | where { |line| $line not-in $env_out.before }
  | parse "{key}={value}"
  | transpose --header-row --as-record
  | if $in == [] { {} } else { $in }
}
