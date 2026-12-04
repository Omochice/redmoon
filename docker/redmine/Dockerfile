FROM redmine:7.0.4@sha256:73ea085954a52f69f202b246b83919826e033a7746dd38db501b6a9753dfec2c

# Pinned to a master commit rather than the v1.2.2 tag because the Redmine 7 icon fix landed after v1.2.2 and no tag carries it yet.
# The list_templates API that redmoon uses answers the same on both.
ADD --chown=redmine:redmine https://github.com/agileware-jp/redmine_issue_templates.git#87360e7db5f274b3572234c3e1806aeb2772f409 plugins/redmine_issue_templates

# Pinned to the 4.6.0 tags, the latest release of both, because an installation normally takes a release rather than the main branch.
# Additional Tags refuses to load without additionals.
ADD --chown=redmine:redmine https://github.com/AlphaNodes/additionals.git#5f5ff955dcff00e5fef47c7609f9e0d4fb038178 plugins/additionals
ADD --chown=redmine:redmine https://github.com/AlphaNodes/additional_tags.git#3d503b183ae9254d89bc8f71a517f1f3ec1662c4 plugins/additional_tags
