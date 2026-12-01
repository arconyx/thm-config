{
  fetchPackwizModpack,
  hash ? null,
}:
fetchPackwizModpack {
  src = ./packwiz;
  # Allow overriding hash for testing
  packHash = if hash == null then "sha256-0BMlppgIzlGsbIyn+ruTN8DFA+Oy0Fs5dOFKMCQSrRM=" else hash;
}
