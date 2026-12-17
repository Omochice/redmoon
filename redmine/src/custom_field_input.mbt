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
