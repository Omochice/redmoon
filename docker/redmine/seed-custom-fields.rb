# Redmine offers no API to create custom fields, so they are written through the models.
# The fields belong to a project of their own because a required field in demo would reject every issue the other live tests create there.
# Their attributes are assigned on every run rather than only on creation, so that re-seeding repairs a field whose project was recreated.
tracker = Tracker.find(1)
project = Project.find_by(identifier: "demo-custom-fields") ||
  Project.create!(name: "Demo custom fields", identifier: "demo-custom-fields")
project.trackers << tracker unless project.trackers.include?(tracker)

severity = IssueCustomField.find_or_initialize_by(name: "redmoon Severity")
severity.update!(
  field_format: "string",
  is_required: true,
  is_for_all: false,
  visible: true,
  trackers: [tracker],
  projects: [project],
)

platforms = IssueCustomField.find_or_initialize_by(name: "redmoon Platforms")
platforms.update!(
  field_format: "list",
  possible_values: ["linux", "macos", "windows"],
  multiple: true,
  is_required: false,
  is_for_all: false,
  visible: true,
  trackers: [tracker],
  projects: [project],
)

# A version custom field has no trackers or projects and applies to every version,
# so it stays optional lest it reject the versions the other live tests create in demo.
codename = VersionCustomField.find_or_initialize_by(name: "redmoon Codename")
codename.update!(
  field_format: "string",
  is_required: false,
  visible: true,
)

# A time entry custom field likewise applies to every time entry,
# so it stays optional lest it reject the entries the other live tests log in demo.
ticket_ref = TimeEntryCustomField.find_or_initialize_by(name: "redmoon Ticket ref")
ticket_ref.update!(
  field_format: "string",
  is_required: false,
  visible: true,
)

# Enumerations accept no writes through the API, so the value the live tests read is set here too.
# The field stays optional because the priorities the other live tests pick carry no value for it.
escalation = IssuePriorityCustomField.find_or_initialize_by(name: "redmoon Escalation")
escalation.update!(
  field_format: "string",
  is_required: false,
  visible: true,
)
urgent = IssuePriority.find_by!(name: "Urgent")
urgent.custom_field_values = { escalation.id.to_s => "page on-call" }
urgent.save!
