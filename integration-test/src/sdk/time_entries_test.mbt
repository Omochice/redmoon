///|
async test "a time entry is created, listed, shown, updated, and deleted" {
  let redmine = @livetest.redmine()
  @livetest.ensure_time_tracking(redmine)
  let activities = redmine |> @enumerations.time_entry_activities()
  assert_false(activities.is_empty())
  let activity_id = activities[0].id
  let spent_on = "2031-06-15"
  let created = redmine
    |> @time_entries.create(
      @time_entries.Create::new(
        hours=1.5,
        project_id=1,
        spent_on~,
        activity_id~,
        comments="time entries integration test",
      ),
    )
  defer @livetest.cleanup(() => redmine |> @time_entries.delete(created.id))
  assert_eq(created.hours, 1.5)
  assert_eq(created.project.id, 1)
  assert_eq(created.activity.id, activity_id)
  assert_eq(created.spent_on, spent_on)
  let listed = redmine
    |> @time_entries.list(
      @time_entries.ListQuery::new(project_id=1, from=spent_on, to=spent_on),
    )
  assert_true(listed.any(fn(entry) { entry.id == created.id }))
  assert_eq(redmine |> @time_entries.show(created.id), created)
  redmine
  |> @time_entries.update(created.id, @time_entries.Update::new(hours=2.0))
  let updated = redmine |> @time_entries.show(created.id)
  assert_eq(updated.hours, 2.0)
  assert_eq(updated.comments, Some("time entries integration test"))
  redmine |> @time_entries.delete(created.id)
  try redmine |> @time_entries.show(created.id) catch {
    @redmine.Response(status~, ..) => assert_eq(status, 404)
    _ => fail("expected Response")
  } noraise {
    _ => fail("expected an error")
  }
}

///|
async test "a time entry custom field is set on create and emptied on update" {
  let redmine = @livetest.redmine()
  @livetest.ensure_time_tracking(redmine)
  let activity_id = (redmine |> @enumerations.time_entry_activities())[0].id
  let probe = redmine
    |> @time_entries.create(
      @time_entries.Create::new(
        hours=0.25,
        project_id=1,
        spent_on="2031-06-15",
        activity_id~,
      ),
    )
  defer @livetest.cleanup(() => redmine |> @time_entries.delete(probe.id))
  // A time entry lists every time entry custom field, unset ones included,
  // so the probe reveals the seeded field's id without the administrator-only listing.
  guard probe.custom_fields
    .unwrap_or([])
    .search_by(field => field.name == "redmoon Ticket ref")
    is Some(index) else {
    fail("redmoon Ticket ref is not seeded; run `task redmine:seed`")
  }
  let ticket_ref = probe.custom_fields.unwrap()[index].id
  let created = redmine
    |> @time_entries.create(
      @time_entries.Create::new(
        hours=0.25,
        project_id=1,
        spent_on="2031-06-15",
        activity_id~,
        custom_fields=[{ id: ticket_ref, value: Single("T-1"), }],
      ),
    )
  defer @livetest.cleanup(() => redmine |> @time_entries.delete(created.id))
  assert_eq(
    shown_ticket_ref(redmine, created.id, ticket_ref),
    Some(Single("T-1")),
  )
  redmine
  |> @time_entries.update(
    created.id,
    @time_entries.Update::new(custom_fields=[
      { id: ticket_ref, value: Single(""), },
    ]),
  )
  assert_eq(shown_ticket_ref(redmine, created.id, ticket_ref), Some(Single("")))
}

///|
async fn shown_ticket_ref(
  redmine : @redmine.Redmine,
  id : Int32,
  field : Int32,
) -> @redmine.CustomFieldValue? {
  let shown = redmine |> @time_entries.show(id)
  guard shown.custom_fields.unwrap_or([]).search_by(f => f.id == field)
    is Some(index) else {
    fail("custom field \{field} missing from time entry \{id}")
  }
  shown.custom_fields.unwrap()[index].value
}
