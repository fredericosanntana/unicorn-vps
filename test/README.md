# test/

## Testes locais com Multipass

```bash
bash test/multipass/launch.sh
multipass shell unicorn-test
```

Dentro da VM, clone o repo e rode scripts.

## BATS (estrutura + syntax)

```bash
sudo apt-get install -y bats
bats test/verify.bats
```

Roda smoke tests em ~1s sem precisar de VPS.

## Docker-in-Docker (CI)

Usado no workflow `.github/workflows/ci-idempotency.yml`.

Para testar local:
```bash
docker build -t unicorn-dind -f test/docker-in-docker/Dockerfile .
docker run --privileged -it --rm unicorn-dind
```

Nota: DinD exige `--privileged` e nem todos os steps vão funcionar (kernel features limitadas). É para idempotência estrutural, não para validar produção.
