# relup.sh <tag> [split folder] [notes file]: upload the split package to a draft release of the private repository, one part at a time, with retries
P=D:/oneui_port/release/${2:-split}; N=../downloads/${3:-relnotes.md}; cd github; R=$(gh repo view --json nameWithOwner --jq .nameWithOwner)
gh release view "$1" >/dev/null 2>&1 || gh release create "$1" --draft --target main --title "One UI 9 · OnePlus Pad 3 (17.0.0.103) $1" --notes-file "$N" >/dev/null || exit 1
# a draft is visible to the owner only; never upload firmware to a published release of a public repository
[ "$(gh repo view --json visibility --jq .visibility)" = PRIVATE ] || [ "$(gh release view "$1" --json isDraft --jq .isDraft)" = true ] || { echo "public repository and published release, stopping"; exit 1; }
for f in "$P"/join.bat "$P"/SHA256SUMS.txt "$P"/*.zip.0*; do for t in 1 2 3; do gh release upload "$1" "$f" --clobber && { echo "$(date +%T) ok ${f##*.}"; break; }; echo "$(date +%T) retry ${f##*.}"; sleep 10; done; done; echo FINISHED
