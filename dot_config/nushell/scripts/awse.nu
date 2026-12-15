export def --env main [profile: string] {
  let creds = (
    # no --duration: anything over 1h makes aws-vault skip the shared MFA
    # session and prompt for MFA again for each role profile
    aws-vault export --format=ini $profile
    | from ini
    | get $profile
    | items { |k, v| { key: ($k | str uppercase), value: $v } }
    | reduce -f {} { |r, acc|
        $acc | upsert $r.key $r.value
      }
  )

  $creds
  | upsert AWS_REGION ($creds.REGION?)
  | upsert AWS_DEFAULT_REGION ($creds.REGION?)
  | reject REGION
  | load-env
}
