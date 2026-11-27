# Hookly ad draft

An ad draft owns an ordered list of photos. An incomplete draft can be saved locally. Hookly checks completeness when the seller previews it.

| Field | Swift type | Meaning |
|---|---|---|
| id, format | UUID, AdFormat | Stable draft ID. Starts in single-photo mode. |
| photos | [DraftPhoto] | Array order is selection order. |
| caption | String | Required for a carousel in this prototype. |
| destination | AdDestination? | An HTTP(S) website with a host, or a messaging inbox ID. |
| location | String? | Selected delivery area. |
| dailyBudgetPaise, durationDays | Int? each | Positive INR minor units per day and a positive number of days. |
| pageID, adAccountID | String? each | Selected Facebook Page and ad account identifiers. |
| photo.id, imagePath | UUID, String | Stable photo identity and a relative path to an image saved by the app. |
| photo.position | Int | Mirrors its array index. Display index + 1 in the picker. |
| photo.background | PhotoBackground? | Original background when empty. Otherwise, two sRGB gradient endpoints. |

## Editing and preview

- Next opens index zero. The current swipe index belongs to the editor view.
- Adding appends. Removing compacts the positions. Apply to all copies both colours from the active photo to each selected photo.
- A carousel draft can start empty and hold up to four photos. This version requires two to four for carousel preview. Single-photo and dynamic-video drafts use one source photo.
- Each checklist row reads its corresponding requirement. Preview uses the same checks across all rows. These are Hookly product rules.
- Encode and decode the draft with Foundation JSONEncoder and JSONDecoder. The app must save image files separately under its media directory. The JSON contains references only.
