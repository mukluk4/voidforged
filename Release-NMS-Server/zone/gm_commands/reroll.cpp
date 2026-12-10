#include "../client.h"
#include "../command.h"
#include "../dynamic_items.h"
#include "../../common/say_link.h"
#include "../../common/strings.h"
#include "../entity.h"

#include <algorithm>

// #reroll: spend a Rift Reroll Token (Hold the Line's weekly chest) at the Warden of the Line to reroll the value
// of one stat line of a dynamic item. The other lines stay as they are. The new value is shown next to the old
// one: take it or keep the old one. The token is spent either way.
namespace {
	constexpr uint32 REROLL_TOKEN = 810017;
	constexpr uint32 WARDEN_NPC   = 1210000;
	constexpr float  WARDEN_RANGE = 30.0f;

	bool AtWarden(Client *c)
	{
		auto t = c->GetTarget();
		return t && t->IsNPC() && t->GetNPCTypeID() == WARDEN_NPC && c->CalculateDistance(t) <= WARDEN_RANGE;
	}

	// Equipped items and the general inventory and its bags (not the cursor or the bank), like #reforge
	EQ::ItemInstance *GetRerollItem(Client *c, int16 slot_id)
	{
		const bool ok = (slot_id >= EQ::invslot::POSSESSIONS_BEGIN && slot_id < EQ::invslot::slotCursor) ||
			(slot_id >= EQ::invbag::GENERAL_BAGS_BEGIN && slot_id <= EQ::invbag::GENERAL_BAGS_END);
		if (!ok) {
			return nullptr;
		}

		auto inst = c->GetInv().GetItem(slot_id);
		return inst && DynamicItemsManager::Instance()->IsDynamicItem(inst->GetID()) ? inst : nullptr;
	}

	void SaveItem(Client *c, int16 slot_id, EQ::ItemInstance *inst)
	{
		database.SaveInventory(c->CharacterID(), inst, slot_id);
		c->SendItemPacket(slot_id, inst, ItemPacketTrade);
		c->CalcBonuses();
	}

	void RerollListItems(Client *c)
	{
		int  found = 0;
		auto list  = [&](int16 slot_id) {
			auto inst = GetRerollItem(c, slot_id);
			if (!inst) {
				return;
			}
			c->Message(
				Chat::White,
				"%s",
				fmt::format("{} {}", Saylink::Create(fmt::format("#reroll {}", slot_id), true, "Reroll"), inst->GetItem()->Name).c_str()
			);
			found++;
		};

		for (int16 slot_id = EQ::invslot::POSSESSIONS_BEGIN; slot_id < EQ::invslot::slotCursor; ++slot_id) {
			list(slot_id);
		}
		for (int16 slot_id = EQ::invbag::GENERAL_BAGS_BEGIN; slot_id <= EQ::invbag::GENERAL_BAGS_END; ++slot_id) {
			list(slot_id);
		}

		if (!found) {
			c->Message(Chat::White, "You aren't carrying any dynamic items. Equip them or put them in your bags (not the bank).");
		}
		else {
			c->Message(Chat::White, "%s", fmt::format("You have {} Rift Reroll Token(s).", c->CountItem(REROLL_TOKEN)).c_str());
		}
	}

	void RerollShowOffer(Client *c, int16 slot_id, const EQ::ItemInstance &inst, EQ::eDynamicAffixID affix, uint64 seed)
	{
		auto mgr = DynamicItemsManager::Instance();
		c->Message(Chat::Yellow, "%s", fmt::format("Rerolling {}: choose one. Your token is already spent.", inst.GetItem()->Name).c_str());

		for (const auto &line : mgr->Roll(inst)) {
			if (line.affix == affix) {
				c->Message(
					Chat::White,
					"%s",
					fmt::format("{} {} (current)", Saylink::Create(fmt::format("#reroll {} keep", slot_id), true, "Keep"), DynamicItemsManager::FormatLine(line)).c_str()
				);
			}
		}

		const auto preview = mgr->GetRerollPreview(inst, affix, seed);
		if (preview.affix != EQ::AFFIX_NONE) {
			c->Message(
				Chat::White,
				"%s",
				fmt::format("{} {} (new)", Saylink::Create(fmt::format("#reroll {} take", slot_id), true, "Take"), DynamicItemsManager::FormatLine(preview)).c_str()
			);
		}
	}

	void RerollShowItem(Client *c, int16 slot_id, const EQ::ItemInstance &inst)
	{
		EQ::eDynamicAffixID affix = EQ::AFFIX_NONE;
		uint64              seed  = 0;
		if (DynamicItemsManager::GetRerollOffer(inst, affix, seed)) {
			RerollShowOffer(c, slot_id, inst, affix, seed);
			return;
		}

		const auto rolled = DynamicItemsManager::Instance()->Roll(inst);
		c->Message(Chat::Yellow, "%s", fmt::format("{}: a reroll costs one Rift Reroll Token (you have {}).", inst.GetItem()->Name, c->CountItem(REROLL_TOKEN)).c_str());
		for (size_t i = 0; i < rolled.size(); ++i) {
			const auto &line = rolled[i];
			const bool  can  = line.low != line.high; // a fixed stat has nothing to reroll
			const auto  link = can ? Saylink::Create(fmt::format("#reroll {} {}", slot_id, i + 1), true, "Reroll") + " " : std::string();
			c->Message(Chat::White, "%s", fmt::format("{}{}", link, DynamicItemsManager::FormatLine(line)).c_str());
		}
		c->Message(Chat::White, "Rerolling keeps the line's stat and rolls a new value in its range. You see the new value before you choose.");
	}

	void SpendToken(Client *c, int16 slot_id, EQ::ItemInstance *inst, uint32 line_number)
	{
		EQ::eDynamicAffixID pending = EQ::AFFIX_NONE;
		uint64              seed    = 0;
		if (DynamicItemsManager::GetRerollOffer(*inst, pending, seed)) {
			c->Message(Chat::Red, "Take the new value or keep the old one first.");
			RerollShowOffer(c, slot_id, *inst, pending, seed);
			return;
		}

		const auto rolled = DynamicItemsManager::Instance()->Roll(*inst);
		if (line_number < 1 || line_number > rolled.size() || rolled[line_number - 1].low == rolled[line_number - 1].high) {
			c->Message(Chat::Red, "That line can't be rerolled.");
			return;
		}

		if (c->CountItem(REROLL_TOKEN) < 1) {
			c->Message(Chat::Red, "You need a Rift Reroll Token. They come from the Best Line of the Week chest.");
			return;
		}

		const auto affix = rolled[line_number - 1].affix;
		c->RemoveItem(REROLL_TOKEN, 1);
		seed = GenerateNewItemSeed();
		DynamicItemsManager::SetRerollOffer(*inst, affix, seed);
		SaveItem(c, slot_id, inst);

		LogInfo(
			"[{}] spent a Rift Reroll Token on [{}] of [{}] (slot [{}])",
			c->GetCleanName(), DynamicItemsManager::AffixCode(affix), inst->GetItem()->Name, slot_id
		);

		RerollShowOffer(c, slot_id, *inst, affix, seed);
	}

	void Choose(Client *c, int16 slot_id, EQ::ItemInstance *inst, bool take)
	{
		EQ::eDynamicAffixID affix = EQ::AFFIX_NONE;
		uint64              seed  = 0;
		if (!DynamicItemsManager::GetRerollOffer(*inst, affix, seed)) {
			c->Message(Chat::Red, "There's no reroll waiting on that item.");
			return;
		}

		DynamicItemsManager::ClearRerollOffer(*inst);
		if (take) {
			DynamicItemsManager::AddReroll(*inst, affix, seed); // rebuilds the item's stats
		}
		SaveItem(c, slot_id, inst);
		DynamicItemsManager::Instance()->SendSummary(c, *inst);
	}
}

void command_reroll(Client *c, const Seperator *sep)
{
	if (sep->argnum == 0) {
		RerollListItems(c);
		return;
	}

	if (!sep->IsNumber(1)) {
		c->Message(Chat::White, "Usage: #reroll - list your dynamic items | #reroll [slot] - an item's lines | #reroll [slot] [line] - spend a token | #reroll [slot] take / keep");
		return;
	}

	const auto slot_id = static_cast<int16>(Strings::ToInt(sep->arg[1]));
	auto       inst    = GetRerollItem(c, slot_id);
	if (!inst) {
		c->Message(Chat::Red, "There's no dynamic item in that slot. Type #reroll to list them.");
		return;
	}

	if (sep->argnum == 1) {
		RerollShowItem(c, slot_id, *inst);
		return;
	}

	// Looking is free anywhere; spending and choosing happen at the Warden
	if (!AtWarden(c)) {
		c->Message(Chat::Red, "Target the Warden of the Line in The Void, and stand close, to reroll.");
		return;
	}

	if (!strcasecmp(sep->arg[2], "keep") || !strcasecmp(sep->arg[2], "take")) {
		Choose(c, slot_id, inst, !strcasecmp(sep->arg[2], "take"));
		return;
	}

	if (sep->IsNumber(2)) {
		SpendToken(c, slot_id, inst, static_cast<uint32>(std::max(Strings::ToInt(sep->arg[2]), 0)));
		return;
	}

	c->Message(Chat::White, "Usage: #reroll [slot] [line] | #reroll [slot] take | #reroll [slot] keep");
}
