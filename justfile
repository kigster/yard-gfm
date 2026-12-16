set shell := ["bash", "-c"]

version := `grep VERSION lib/yard/gfm/version.rb | awk '{print $3}' | tr -d '"' | tr -d '\n'`
repo := 'git@github.com:kigster/yard-gfm.git'

rbenv := 'eval "$(rbenv init - bash 2>/dev/null || true)"; bundle exec '

# 1Password secret reference for the RubyGems TOTP, and the full path to `op`,
# because a recipe does not inherit an interactive shell's PATH. The account
# comes from OP_ACCOUNT, exported outside this public repository.
op := '/opt/homebrew/bin/op'
otp_ref := 'op://open-source-repos/ruby-gems/one-time password?attribute=otp'

gem_name := 'yard-gfm'
gem_file := 'pkg/' + gem_name + '-' + version + '.gem'
gem_url := 'https://rubygems.org/gems/' + gem_name

[no-exit-message]
recipes:
    just --choose

# Install the dependencies
install:
    bin/setup

# Lint with rubocop
lint:
    {{ rbenv }} rubocop

# Autocorrect with rubocop
format:
    {{ rbenv }} rubocop -a

# Run the specs
test *args:
    {{ rbenv }} rspec {{ args }}

# Check that every public object is documented
doc-coverage:
    {{ rbenv }} yard stats --list-undoc | tee /dev/stderr | grep -q '100.00% documented'

# Lint, test and check documentation coverage, as CI does
ci: lint test doc-coverage

# Generate the YARD site into doc/, with this plugin, and open it
doc:
    {{ rbenv }} rake doc

# Print the gem's version
version:
    @echo "{{ version }}"

# Delete generated files
clean:
    {{ rbenv }} rake clean

# Make the shipped files readable by everyone, whatever the umask
permissions:
    {{ rbenv }} rake permissions

# Build the .gem and push it to RubyGems; the OTP comes from 1Password unless passed
publish otp="": permissions
    #!/usr/bin/env bash
    set -euo pipefail
    eval "$(rbenv init - bash 2>/dev/null || true)"

    mkdir -p pkg
    gem build {{ gem_name }}.gemspec --output "{{ gem_file }}"

    # `|| true` is load-bearing: under `set -e` a failed `op read` would abort
    # the recipe before the prompting fallback below could run.
    otp="{{ otp }}"
    [[ -n "${otp}" ]] || otp=$({{ op }} read "{{ otp_ref }}" 2>/dev/null || true)

    if [[ -n "${otp}" ]]; then
        gem push "{{ gem_file }}" --otp "${otp}"
    else
        echo "rubygems: no OTP available, gem push will prompt if 2FA is required."
        gem push "{{ gem_file }}"
    fi

    echo "published {{ gem_name }} {{ version }} → {{ gem_url }}"
    open "{{ gem_url }}" 2>/dev/null || xdg-open "{{ gem_url }}" 2>/dev/null || true

# Tag v{{ version }}, force-push that tag, and publish the GitHub release
release:
    git fetch --tags
    git tag -f "v{{ version }}"
    git push -f {{ repo }} "refs/tags/v{{ version }}"
    gh release delete -y "v{{ version }}" --repo {{ repo }} 2>/dev/null || true
    gh release create "v{{ version }}" --generate-notes --repo {{ repo }}
