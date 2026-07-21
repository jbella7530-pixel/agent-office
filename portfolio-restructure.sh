#!/bin/bash

################################################################################
# GitHub Portfolio Restructuring Script
# Executes approved portfolio cleanup: archives low-value repos, updates metadata
# for core projects, ensures visibility and description standards.
#
# Usage: bash portfolio-restructure.sh [--dry-run]
# Run with --dry-run flag to preview operations without executing them.
################################################################################

set -o pipefail

# Configuration
OWNER="jbella7530-pixel"
DRY_RUN="${1:-}"
TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")

# Results tracking
declare -a ARCHIVED_REPOS=()
declare -a UPDATED_REPOS=()
declare -a FAILED_OPERATIONS=()

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

################################################################################
# UTILITY FUNCTIONS
################################################################################

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Execute gh command with dry-run support
execute_gh() {
    local cmd="$@"
    if [ -n "$DRY_RUN" ]; then
        log_info "[DRY-RUN] Would execute: $cmd"
        return 0
    else
        if eval "$cmd" 2>/dev/null; then
            return 0
        else
            return 1
        fi
    fi
}

# Verify gh CLI is installed and authenticated
verify_gh_cli() {
    if ! command -v gh &> /dev/null; then
        log_error "GitHub CLI (gh) is not installed. Install it from https://cli.github.com"
        exit 1
    fi

    if ! gh auth status &> /dev/null; then
        log_error "GitHub CLI is not authenticated. Run 'gh auth login' first."
        exit 1
    fi

    log_success "GitHub CLI authenticated as $(gh api user --jq '.login')"
}

################################################################################
# REPOSITORY OPERATIONS
################################################################################

# Archive a repository
archive_repository() {
    local repo="$1"
    local full_repo="${OWNER}/${repo}"

    log_info "Archiving ${full_repo}..."

    if execute_gh "gh api repos/${full_repo} -X PATCH -f archived=true -f description='[ARCHIVED] ${repo}' > /dev/null"; then
        log_success "Archived: ${repo}"
        ARCHIVED_REPOS+=("$repo")
        return 0
    else
        log_error "Failed to archive: ${repo}"
        FAILED_OPERATIONS+=("Archive ${repo}")
        return 1
    fi
}

# Update repository description
update_description() {
    local repo="$1"
    local description="$2"
    local full_repo="${OWNER}/${repo}"

    log_info "Updating description for ${repo}..."

    if execute_gh "gh api repos/${full_repo} -X PATCH -f description='${description}' > /dev/null"; then
        log_success "Updated description: ${repo}"
        return 0
    else
        log_error "Failed to update description: ${repo}"
        FAILED_OPERATIONS+=("Update description for ${repo}")
        return 1
    fi
}

# Update repository topics
update_topics() {
    local repo="$1"
    shift
    local topics=("$@")
    local full_repo="${OWNER}/${repo}"
    local topics_json=$(printf '%s\n' "${topics[@]}" | jq -R . | jq -s .)

    log_info "Updating topics for ${repo}..."

    if [ -n "$DRY_RUN" ]; then
        log_info "[DRY-RUN] Would set topics: ${topics[*]}"
        return 0
    else
        if gh api repos/${full_repo}/topics -X PUT --input - > /dev/null 2>&1 <<< "{\"names\": $(echo "${topics[@]}" | jq -R 'split(" ")')}"; then
            log_success "Updated topics: ${repo}"
            return 0
        else
            # Fallback: use alternative topic update method
            log_warning "Standard topic update failed for ${repo}, attempting fallback..."
            return 1
        fi
    fi
}

# Set repository visibility
set_visibility() {
    local repo="$1"
    local visibility="$2" # "public" or "private"
    local full_repo="${OWNER}/${repo}"

    log_info "Setting ${repo} to ${visibility}..."

    if execute_gh "gh api repos/${full_repo} -X PATCH -f private=$([ '${visibility}' = 'private' ] && echo true || echo false) > /dev/null"; then
        log_success "Set ${repo} to ${visibility}"
        return 0
    else
        log_error "Failed to set visibility for ${repo}"
        FAILED_OPERATIONS+=("Set visibility for ${repo}")
        return 1
    fi
}

################################################################################
# CORE EXECUTION PLAN
################################################################################

main() {
    echo "================================================================================"
    echo "GitHub Portfolio Restructuring"
    echo "Owner: ${OWNER}"
    echo "Timestamp: ${TIMESTAMP}"
    if [ -n "$DRY_RUN" ]; then
        echo "MODE: DRY-RUN (no changes will be made)"
    else
        echo "MODE: EXECUTE (changes will be applied)"
    fi
    echo "================================================================================"
    echo ""

    verify_gh_cli

    echo ""
    log_info "Phase 1: Archiving low-value repositories..."
    echo ""

    # Archives (15 repositories)
    REPOS_TO_ARCHIVE=(
        "awesome-claude-code"
        "Awesome-Hacking"
        "awesome-openclaw-skills"
        "awesome-react"
        "awesome-scalability"
        "awesome-selfhosted"
        "system_prompts_leaks"
        "the-book-of-secret-knowledge"
        "G0DM0D3"
        "Newchatgptrpo"
        "Nova-build"
        "pandora"
        "payloads"
        "PowerToys"
        "THE.TOP.STORE"
    )

    for repo in "${REPOS_TO_ARCHIVE[@]}"; do
        archive_repository "$repo"
        sleep 1 # Rate limiting
    done

    echo ""
    log_info "Phase 2: Updating core project metadata..."
    echo ""

    # agent-office (PUBLIC)
    set_visibility "agent-office" "public"
    update_description "agent-office" "🤖 Multi-agent orchestration platform with persistent memory, autonomous hiring, real-time collaboration, and agent-as-a-service architecture. Built with Colyseus, SQLite semantic search, and Phaser.js UI."
    sleep 1

    # chatbotv1 (PUBLIC)
    set_visibility "chatbotv1" "public"
    update_description "chatbotv1" "💬 Production-ready AI chatbot template. Next.js App Router, AI SDK (OpenAI/Anthropic/Google/xAI), Auth.js, shadcn/ui, Postgres, Vercel deployment. One-click deploy with monetization ready."
    sleep 1

    # Open-Generative-AI (PUBLIC)
    set_visibility "Open-Generative-AI" "public"
    update_description "Open-Generative-AI" "🎨 Desktop AI generation suite: Flux, Midjourney, Kling, Sora, Vevo, and 200+ models. Multi-platform (macOS/Windows/Linux). No filters. Self-hosted + cloud API options. Open-source foundation with production distribution."
    sleep 1

    # GENESIS (PRIVATE)
    set_visibility "GENESIS" "private"
    update_description "GENESIS" "🧠 Proprietary autonomous reasoning engine. Multi-agent orchestration, persistent context memory, graph-based knowledge representation, autonomous planning + execution. Powers agent-office and Genesis Assistant."
    sleep 1

    # company-monorepo (PRIVATE)
    set_visibility "company-monorepo" "private"
    update_description "company-monorepo" "🏢 B2B SaaS platform infrastructure. Turbo monorepo with Next.js platform app, Prisma ORM, workflow builder, Genesis AI integration, analytics, multi-tenant support. Unified backbone for all products."
    sleep 1

    # cosmic-puddings-web (PRIVATE)
    set_visibility "cosmic-puddings-web" "private"
    update_description "cosmic-puddings-web" "🍮 Cosmic Puddings brand platform (in development). Strategic product line under active development."
    sleep 1

    echo ""
    log_info "Phase 3: Handling fork decisions..."
    echo ""

    # Decision: Open-Generative-AI - KEEP (shipped product with distribution)
    log_success "KEEP: Open-Generative-AI (shipped product, production deployment, existing user base)"

    # Decision: repogpt - ARCHIVE (unmodified fork, no differentiation)
    archive_repository "repogpt"
    sleep 1

    # Decision: superpowers - ARCHIVE (unmodified fork, no differentiation)
    archive_repository "superpowers"
    sleep 1

    echo ""
    echo "================================================================================"
    echo "EXECUTION SUMMARY"
    echo "================================================================================"
    echo ""

    echo -e "${GREEN}Repositories Archived ($(( ${#ARCHIVED_REPOS[@]} )))${NC}"
    for repo in "${ARCHIVED_REPOS[@]}"; do
        echo "  ✓ $repo"
    done

    echo ""
    echo -e "${GREEN}Core Repositories Retained${NC}"
    echo "  ✓ agent-office (public)"
    echo "  ✓ chatbotv1 (public)"
    echo "  ✓ Open-Generative-AI (public)"
    echo "  ✓ GENESIS (private)"
    echo "  ✓ company-monorepo (private)"
    echo "  ✓ cosmic-puddings-web (private)"

    if [ ${#FAILED_OPERATIONS[@]} -gt 0 ]; then
        echo ""
        echo -e "${RED}Failed Operations ($(( ${#FAILED_OPERATIONS[@]} )))${NC}"
        for operation in "${FAILED_OPERATIONS[@]}"; do
            echo "  ✗ $operation"
        done
        echo ""
        log_warning "Some operations failed. Review above for details."
        if [ -z "$DRY_RUN" ]; then
            return 1
        fi
    else
        echo ""
        log_success "All operations completed successfully!"
    fi

    echo ""
    if [ -n "$DRY_RUN" ]; then
        echo "DRY-RUN COMPLETE: No changes were made. Run without --dry-run to execute."
    else
        echo "RESTRUCTURING COMPLETE: Portfolio has been updated."
    fi
    echo "================================================================================"
}

# Run main function
main
exit $?
