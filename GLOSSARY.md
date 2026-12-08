# Market List

A shared shopping list app: people organise what they need to buy and check it off as they shop.

## Language

**Group**:
A set of people who share Lists. A person can belong to several Groups.
_Avoid_: Family, household, team

**Personal Group**:
The Group every person gets automatically when they first sign in, with themselves as its only member.
_Avoid_: Default group, private list

**List**:
A named collection of Items to buy, belonging to a Group.
_Avoid_: Shopping list, cart

**Item**:
One thing to buy on a List, described by a free-text name (at most 30 characters) and an optional quantity, a whole number from 1 to 99 with no unit.
_Avoid_: Product, entry

**Checked Item**:
An Item someone has marked as bought. It stays on the List, below the unchecked Items, until it is unchecked or cleared.
_Avoid_: Done, completed, purchased

**Clear checked**:
Removing every Checked Item from a List at once.
_Avoid_: Clean up, archive

**Clear list**:
Removing every Item, checked or not, from a List. The List itself remains.
_Avoid_: Reset, delete list

**Account deletion**:
Removing a person's Personal Group, its Lists and Items, and their sign-in account. It cannot be undone.
_Avoid_: Close account, deactivate
