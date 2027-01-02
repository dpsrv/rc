#!/bin/sh

cd /mnt/data/dpsrv/rc
git config --global --add safe.directory /mnt/data/dpsrv/rc
git config --global commit.gpgsign false
git config --global user.email 'rc@dpsrv.me'
git config --global user.name 'rc'
git config --global credential.helper 'store --file ~/.git-credentials'

git fetch
fetched=$?
# Someone else may have pushed since our last "updated" commit went out (or didn't): replay ours on
# top of theirs. A plain pull stops at "divergent branches", and then nothing syncs until fixed by hand.
git pull -q --rebase --autostash || { echo "rc: pull --rebase failed, aborting the rebase" >&2; git rebase --abort 2>/dev/null; }

# -uall: list files inside new directories too (e.g. a new letsencrypt lineage), not just the directory
GIT_CHANGES=$(git status --porcelain -uall |awk '{ print $2 }'|grep -v '/$')
if [ -n "$GIT_CHANGES" ]; then
	git add $GIT_CHANGES
	git commit -a -m updated
	git push
fi

ns=dpsrv

[ -L /etc/letsencrypt ] || ln -s /mnt/data/dpsrv/rc/secrets/letsencrypt /etc/letsencrypt

kubectl -n istio-system create secret tls domain-credential \
	--cert=/mnt/data/dpsrv/rc/secrets/letsencrypt/live/domain/fullchain.pem \
	--key=/mnt/data/dpsrv/rc/secrets/letsencrypt/live/domain/privkey.pem \
	--dry-run=client -o yaml | kubectl apply -f - | grep -v unchanged || true

