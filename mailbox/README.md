# The mailbox

The small server behind **Pen Pal**, **Message in a Bottle** and **Time Capsule Post**. It is one Cloudflare Worker with one D1 database, and it fits easily in Cloudflare's free plan.

- Only people with an invitation can use it, and they see only the people in their own circle.
- A letter waits until its day comes and it is collected. Then it is deleted.
- Letters are not encrypted while they wait: whoever runs the mailbox could read them. Tell your friends so.
- Friends without a reader can use it from any browser, at the mailbox's own address.

## Set it up

1. In Cloudflare, make a D1 database, open its console and run `schema.sql`.
2. Make a Worker and paste in `worker.js`.
3. In the Worker's settings, bind the database as `DB`, and add a secret called `OWNER_KEY`: a long password of your own (12 characters or more).
4. Open `https://YOUR-WORKER/owner`, type the owner key, and make an invitation for each person.

## Join from a reader

Press "Save mailbox.txt for the reader" beside an invitation and copy the file to the app's folder in `AppFiles` on the card, or type the address and the invitation in the app. The same invitation works in all three apps and in a browser, for the same person.

Test it with `npm i miniflare@4` and `node mailbox/test/mailbox.test.mjs`.
