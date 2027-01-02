// Imported FIRST by every self-test that makes a practice repository (2026-12-28: one, run with GIT_DIR set, wrote a commit and core.worktree into the shared .git). The variables that point git at a
// repository are taken out of this process's environment, so its git calls, and those of every script it starts, find the repository from their own folder. tools/git-env-selftest.mjs holds the list to it.
export const GIT_REPO_VARS = ['GIT_DIR', 'GIT_WORK_TREE', 'GIT_IMPLICIT_WORK_TREE', 'GIT_INDEX_FILE', 'GIT_COMMON_DIR', 'GIT_OBJECT_DIRECTORY', 'GIT_ALTERNATE_OBJECT_DIRECTORIES', 'GIT_NAMESPACE', 'GIT_PREFIX',
  'GIT_CONFIG', 'GIT_CONFIG_PARAMETERS', 'GIT_CONFIG_COUNT', 'GIT_GRAFT_FILE', 'GIT_SHALLOW_FILE', 'GIT_REPLACE_REF_BASE', 'GIT_NO_REPLACE_OBJECTS'];
for (const v of GIT_REPO_VARS) delete process.env[v];
