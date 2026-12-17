///|
/// A custom field value to write.
#derive(ToJson, Eq, Debug)
pub(all) struct CustomFieldInput {
  id : Int32
  value : CustomFieldValue
}

///|
pub extend CustomFieldInput with Eq::{equal, not_equal}

///|
pub extend CustomFieldInput with @debug.Debug::{to_repr}

///|
pub extend CustomFieldInput with ToJson::{to_json}

///|
/// Encodes custom field values as the `custom_fields` request member for `present_members`.
///
/// ```mbt check
/// test {
///   let encoded = @redmine.CustomFieldInput::to_member(
///     Some([@redmine.CustomFieldInput::{ id: 3, value: Single("high"), }]),
///   )
///   assert_eq(
///     encoded,
///     Some(Json::array([Json::object({ "id": Json(3), "value": Json("high") })])),
///   )
///   assert_true(@redmine.CustomFieldInput::to_member(None) is None)
/// }
/// ```
pub fn CustomFieldInput::to_member(fields : Array[CustomFieldInput]?) -> Json? {
  fields.map(ToJson::to_json)
}
