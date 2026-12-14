// The filter screens (CodeDefinedGUI 1.14.0's layout) and the authoritative component edits they
// end with. Edits are kept on the client until the confirm button sends them, as in Java.
//
// Positions are GUI coordinates of the default 1280x720 window (427x240 at GUI scale 3).
export async function runCustom(call, assert) {
  const out = [];
  const step = async (name, args) => {
    const reply = await call(args);
    out.push({name, args, reply});
    return reply;
  };
  const click = (name, [x, y]) => step(name, ['click-at', String(x), String(y)]);
  const held = async name => JSON.stringify(await step(name, ['command', 'data', 'get', 'entity', '@s', 'SelectedItem']));
  const open = async name => {
    await step('aim at sky for ' + name, ['look', '0', '-90']);
    await step('open ' + name, ['use-item']);
    await step(name + ' frame', ['wait', '4']);
    const screen = await step(name + ' screen', ['screen']);
    assert.ok(JSON.stringify(screen).includes('mod'), name + ' did not open: ' + JSON.stringify(screen));
  };
  const closed = async name => {
    await step(name + ' settle', ['wait', '10']);
    assert.equal((await step(name + ' closed', ['screen'])).screen, 'playing', 'confirm must close the screen');
  };

  // ---- list filter --------------------------------------------------------
  const LIST = {hotbar0: [140.7, 202.7], slot0: [138.7, 44.7], deny: [132.7, 97], components: [175, 97], confirm: [296, 97]};
  await step('source apple', ['give', 'minecraft:apple', '1']);
  await step('list filter', ['give', 'theurgy:list_filter', '1']);
  await step('select list filter', ['select', 'theurgy:list_filter']);
  await open('list filter');
  await step('list screenshot', ['screenshot', 'filter-list.png']);
  await click('pick the apple from the shown inventory', LIST.hotbar0);
  await click('put its ghost into the first slot', LIST.slot0);
  await click('deny mode', LIST.deny);
  await click('respect components', LIST.components);
  await step('edited list frame', ['wait', '4']);
  await step('edited list screenshot', ['screenshot', 'filter-list-edited.png']);
  const pending = await held('list before confirm');
  assert.ok(!pending.includes('minecraft:apple'), 'nothing reaches the server before confirm: ' + pending);
  await click('confirm list', LIST.confirm);
  await closed('list');
  const listText = await held('list authoritative NBT');
  assert.ok(listText.includes('minecraft:apple'), 'ghost apple must reach server filter contents: ' + listText);
  assert.ok(listText.includes('deny'), 'deny mode must be authoritative: ' + listText);
  assert.ok(listText.includes('respect_data_components: 1b'), 'component mode must be authoritative: ' + listText);

  await open('list filter again');
  await click('remove apple ghost', LIST.slot0);
  await step('removed frame', ['wait', '2']);
  await click('confirm removal', LIST.confirm);
  await closed('removal');
  const removed = await held('removed authoritative NBT');
  assert.ok(!removed.includes('minecraft:apple'), 'ghost removal must be authoritative: ' + removed);
  assert.ok(removed.includes('deny'), 'the mode survives the removal: ' + removed);

  // ---- attribute filter ---------------------------------------------------
  const ATTRIBUTE = {hotbar0: [140.7, 196], reference: [120, 52], add: [291.7, 52], confirm: [310, 90]};
  await step('attribute filter', ['give', 'theurgy:attribute_filter', '1']);
  await step('select attribute filter', ['select', 'theurgy:attribute_filter']);
  await open('attribute filter');
  await step('attribute screenshot', ['screenshot', 'filter-attribute.png']);
  await click('pick the apple as the reference', ATTRIBUTE.hotbar0);
  await click('put it into the reference slot', ATTRIBUTE.reference);
  await step('reference frame', ['wait', '4']);
  await click('add the shown attribute', ATTRIBUTE.add);
  await step('rule frame', ['wait', '4']);
  await step('edited attribute screenshot', ['screenshot', 'filter-attribute-edited.png']);
  await click('confirm attribute', ATTRIBUTE.confirm);
  await closed('attribute');
  const attributeText = await held('attribute authoritative NBT');
  assert.ok(attributeText.includes('attribute_filter_reference') && attributeText.includes('minecraft:apple'),
    'the reference item must be authoritative: ' + attributeText);
  assert.ok(attributeText.includes('codedefinedgui:standard') && attributeText.includes('consumable'),
    "the apple's first attribute (consumable) must be stored as a rule: " + attributeText);
  assert.ok(attributeText.includes('inverted: 0b'), 'a plain add is not inverted: ' + attributeText);
  return out;
}

export default {name: 'filter-ui', runCustom};
