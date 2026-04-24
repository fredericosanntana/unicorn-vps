#!/usr/bin/env bats
# Smoke tests para estrutura do repo.

@test "SKILL.md existe e tem frontmatter" {
  [ -f SKILL.md ]
  head -1 SKILL.md | grep -qx -- '---'
}

@test "CLAUDE.md existe" {
  [ -f CLAUDE.md ]
}

@test "README.md existe" {
  [ -f README.md ]
}

@test "LICENSE existe e é MIT" {
  [ -f LICENSE ]
  grep -q "MIT License" LICENSE
}

@test "Todos scripts L1 existem e são executáveis" {
  for s in 00_preflight 10_swap 20_admin_user 30_ssh_harden 40_ufw 50_fail2ban 60_unattended 70_docker 80_traefik 90_landing; do
    [ -x "scripts/${s}.sh" ]
  done
}

@test "Scripts L1 têm sintaxe bash válida" {
  for s in scripts/*.sh scripts/lib/*.sh; do
    bash -n "$s"
  done
}

@test "scripts/verify.sh existe e é executável" {
  [ -x scripts/verify.sh ]
}

@test "scripts/rollback.sh existe e é executável" {
  [ -x scripts/rollback.sh ]
}

@test "Playbook L1 existe" {
  [ -f playbooks/L1-seed.yaml ]
}

@test "Docs mínimos existem" {
  for d in 00-getting-started 01-why-hardening 02-levels 03-first-deploy 04-troubleshooting 05-cost-comparison; do
    [ -f "docs/${d}.md" ]
  done
}

@test "journal.sh status funciona" {
  run bash scripts/lib/journal.sh status
  [ "$status" -eq 0 ]
}
