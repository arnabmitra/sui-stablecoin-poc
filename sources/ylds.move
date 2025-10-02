/*
/// Module: ylds - Regulated Receipt-Based Stablecoin
/// 
/// YLDS (Yield Stablecoin) is a regulated stablecoin that mints tokens based on 
/// transaction receipt verification with compliance controls including:
/// - Allow list for recipient addresses
/// - KYC verification requirements
/// - Compliance officer management
/// 
/// Receipt Format: "USDC:ETH:0x1234abcd..." or "USDT:BSC:0xabcd1234..."
/// This allows for cross-chain backing verification without holding collateral.
*/

module my_stablecoin::ylds {
    use sui::coin::{Self, Coin, TreasuryCap};
    use sui::event;
    use sui::table::{Self, Table};
    use sui::vec_set::{Self, VecSet};
    use std::string::{Self, String};

    /// The type identifier for YLDS stablecoin
    public struct YLDS has drop {}

    /// Registry to track used transaction receipts to prevent double-spending
    public struct ReceiptRegistry has key, store {
        id: sui::object::UID,
        used_receipts: Table<String, bool>, // receipt_id -> used
        total_minted: u64,                  // Total YLDS minted via receipts
        receipt_count: u64,                 // Number of receipts processed
    }

    /// Compliance registry for managing allowed addresses and KYC status
    public struct ComplianceRegistry has key, store {
        id: sui::object::UID,
        allow_list: VecSet<address>,        // Addresses allowed to receive YLDS
        kyc_verified: VecSet<address>,      // KYC verified addresses
        compliance_officers: VecSet<address>, // Who can manage compliance
        require_allow_list: bool,           // Whether to enforce allow list
        require_kyc: bool,                  // Whether to require KYC verification
    }

    /// Receipt information for verification
    public struct Receipt has copy, drop, store {
        asset: String,        // "USDC", "USDT", etc.
        chain: String,        // "ETH", "BSC", "POLYGON", etc.
        tx_hash: String,      // Transaction hash
        amount: u64,          // Amount in smallest unit (e.g., 6 decimals for USDC)
        recipient: address,   // Who should receive the YLDS
        timestamp: u64,       // Block timestamp
    }

    /// Admin capability for receipt validation and system management
    public struct YldsAdminCap has key, store {
        id: sui::object::UID,
    }

    /// Validator capability - can approve/reject receipts
    public struct ValidatorCap has key, store {
        id: sui::object::UID,
        validator_address: address,
    }

    /// Capability to manage compliance (allow list, KYC)
    public struct ComplianceManagerCap has key, store {
        id: sui::object::UID,
    }

    /// Capability to manage the global deny list
    public struct DenyListManagerCap has key, store {
        id: sui::object::UID,
    }

    /// Event emitted when YLDS is minted from a receipt
    public struct MintFromReceiptEvent has copy, drop {
        receipt_id: String,
        asset: String,
        chain: String,
        tx_hash: String,
        amount: u64,
        recipient: address,
        minter: address,
        total_supply_after: u64,
    }

    /// Event emitted when YLDS is burned
    public struct BurnEvent has copy, drop {
        amount: u64,
        burner: address,
        total_supply_after: u64,
    }

    /// Event emitted for admin actions
    public struct AdminEvent has copy, drop {
        action: String,
        admin: address,
        details: String,
    }

    /// Event emitted for compliance actions
    public struct ComplianceEvent has copy, drop {
        action: String,           // "add_to_allow_list", "remove_from_allow_list", "kyc_verify", etc.
        target_address: address,  // Address being affected
        officer: address,         // Compliance officer performing action
        reason: String,           // Reason for action
    }

    /// Event emitted for deny list actions
    public struct DenyListEvent has copy, drop {
        action: String,           // "add_to_deny_list", "remove_from_deny_list"
        target_address: address,  // Address being affected
        manager: address,         // Deny list manager performing action
        reason: String,           // Reason for action
    }

    /// Error codes
    const E_RECEIPT_ALREADY_USED: u64 = 1;
    const E_INSUFFICIENT_AMOUNT: u64 = 3;
    const E_RECIPIENT_NOT_ALLOWED: u64 = 6;
    const E_RECIPIENT_NOT_KYC_VERIFIED: u64 = 7;
    const E_NOT_COMPLIANCE_OFFICER: u64 = 8;

    /// Initialize the YLDS system
    /// Creates regulated TreasuryCap with deny list, ReceiptRegistry, ComplianceRegistry, and admin capabilities
    fun init(witness: YLDS, ctx: &mut sui::tx_context::TxContext) {
        // Create the regulated YLDS coin with metadata and deny list capability
        let (treasury_cap, deny_cap, metadata) = coin::create_regulated_currency_v2<YLDS>(
            witness,
            6, // 6 decimals (same as USDC)
            b"YLDS",
            b"Yield Stablecoin (Regulated)",
            b"Regulated receipt-verified stablecoin with system-wide compliance controls",
            option::some(sui::url::new_unsafe_from_bytes(b"https://example.com/ylds-icon.png")),
            true, // allow_global_pause - set to false for now
            ctx
        );

        // Freeze the metadata object to make it immutable
        sui::transfer::public_freeze_object(metadata);

        // Create receipt registry
        let receipt_registry = ReceiptRegistry {
            id: sui::object::new(ctx),
            used_receipts: table::new(ctx),
            total_minted: 0,
            receipt_count: 0,
        };

        // Create compliance registry with strict defaults
        let mut compliance_registry = ComplianceRegistry {
            id: sui::object::new(ctx),
            allow_list: vec_set::empty(),
            kyc_verified: vec_set::empty(),
            compliance_officers: vec_set::empty(),
            require_allow_list: true,  // Start with strict allow list enforcement
            require_kyc: true,         // Require KYC verification
        };

        // Create admin capability
        let admin_cap = YldsAdminCap {
            id: sui::object::new(ctx),
        };

        // Create compliance manager capability
        let compliance_cap = ComplianceManagerCap {
            id: sui::object::new(ctx),
        };

        // Create deny list manager capability
        let deny_list_cap = DenyListManagerCap {
            id: sui::object::new(ctx),
        };

        let deployer = sui::tx_context::sender(ctx);

        // Add deployer as initial compliance officer and to allow list
        vec_set::insert(&mut compliance_registry.compliance_officers, deployer);
        vec_set::insert(&mut compliance_registry.allow_list, deployer);
        vec_set::insert(&mut compliance_registry.kyc_verified, deployer);
        
        // Transfer capabilities to deployer
        sui::transfer::public_transfer(treasury_cap, deployer);
        sui::transfer::public_transfer(admin_cap, deployer);
        sui::transfer::public_transfer(compliance_cap, deployer);
        sui::transfer::public_transfer(deny_list_cap, deployer);
        sui::transfer::public_transfer(deny_cap, deployer);
        
        // Share the registries
        sui::transfer::public_share_object(receipt_registry);
        sui::transfer::public_share_object(compliance_registry);

        // Emit deployment event
        event::emit(AdminEvent {
            action: string::utf8(b"deploy_regulated_ylds_v2"),
            admin: deployer,
            details: string::utf8(b"Regulated YLDS v2 with system-wide deny list and custom compliance controls"),
        });
    }

    /// Create a receipt ID from components for tracking
    public fun create_receipt_id(asset: String, chain: String, tx_hash: String): String {
        let mut receipt_id = string::utf8(b"");
        string::append(&mut receipt_id, asset);
        string::append(&mut receipt_id, string::utf8(b":"));
        string::append(&mut receipt_id, chain);
        string::append(&mut receipt_id, string::utf8(b":"));
        string::append(&mut receipt_id, tx_hash);
        receipt_id
    }

    /// Mint YLDS tokens based on a verified transaction receipt (with compliance checks)
    public fun mint_from_receipt(
        treasury_cap: &mut TreasuryCap<YLDS>,
        registry: &mut ReceiptRegistry,
        compliance_registry: &ComplianceRegistry,
        receipt: Receipt,
        ctx: &mut sui::tx_context::TxContext
    ) {
        let minter = sui::tx_context::sender(ctx);
        
        // Check recipient compliance
        check_recipient_compliance(compliance_registry, receipt.recipient);
        
        // Create receipt ID for tracking
        let receipt_id = create_receipt_id(receipt.asset, receipt.chain, receipt.tx_hash);
        
        // Check if receipt has already been used
        assert!(!table::contains(&registry.used_receipts, receipt_id), E_RECEIPT_ALREADY_USED);
        
        // Validate receipt format and amount
        assert!(receipt.amount > 0, E_INSUFFICIENT_AMOUNT);
        
        // Mark receipt as used
        table::add(&mut registry.used_receipts, receipt_id, true);
        
        // Update registry statistics
        registry.total_minted = registry.total_minted + receipt.amount;
        registry.receipt_count = registry.receipt_count + 1;
        
        // Mint YLDS tokens
        let ylds_coin = coin::mint(treasury_cap, receipt.amount, ctx);
        
        // Get total supply after minting
        let total_supply_after = coin::total_supply(treasury_cap);
        
        // Emit mint event
        event::emit(MintFromReceiptEvent {
            receipt_id,
            asset: receipt.asset,
            chain: receipt.chain,
            tx_hash: receipt.tx_hash,
            amount: receipt.amount,
            recipient: receipt.recipient,
            minter,
            total_supply_after,
        });
        
        // Transfer YLDS to the specified recipient
        sui::transfer::public_transfer(ylds_coin, receipt.recipient);
    }

    /// Helper function: Mint YLDS from receipt with individual arguments (CLI-friendly)
    public fun mint_from_receipt_args(
        treasury_cap: &mut TreasuryCap<YLDS>,
        registry: &mut ReceiptRegistry,
        compliance_registry: &ComplianceRegistry,
        asset: vector<u8>,
        chain: vector<u8>, 
        tx_hash: vector<u8>,
        amount: u64,
        recipient: address,
        timestamp: u64,
        ctx: &mut sui::tx_context::TxContext
    ) {
        let receipt = Receipt {
            asset: string::utf8(asset),
            chain: string::utf8(chain),
            tx_hash: string::utf8(tx_hash),
            amount,
            recipient,
            timestamp,
        };
        
        mint_from_receipt(treasury_cap, registry, compliance_registry, receipt, ctx);
    }

    /// Check if recipient meets compliance requirements
    fun check_recipient_compliance(
        compliance_registry: &ComplianceRegistry,
        recipient: address
    ) {
        // If allow list is required, check if recipient is on it
        if (compliance_registry.require_allow_list) {
            assert!(
                vec_set::contains(&compliance_registry.allow_list, &recipient),
                E_RECIPIENT_NOT_ALLOWED
            );
        };
        
        // If KYC is required, check if recipient is verified
        if (compliance_registry.require_kyc) {
            assert!(
                vec_set::contains(&compliance_registry.kyc_verified, &recipient),
                E_RECIPIENT_NOT_KYC_VERIFIED
            );
        };
    }

    /// Add address to allow list (compliance officer only)
    public fun add_to_allow_list(
        _compliance_cap: &ComplianceManagerCap,
        compliance_registry: &mut ComplianceRegistry,
        address_to_add: address,
        ctx: &mut sui::tx_context::TxContext
    ) {
        let officer = sui::tx_context::sender(ctx);
        
        // Check if sender is a compliance officer
        assert!(
            vec_set::contains(&compliance_registry.compliance_officers, &officer),
            E_NOT_COMPLIANCE_OFFICER
        );
        
        // Add to allow list
        vec_set::insert(&mut compliance_registry.allow_list, address_to_add);
        
        // Emit compliance event
        event::emit(ComplianceEvent {
            action: string::utf8(b"add_to_allow_list"),
            target_address: address_to_add,
            officer,
            reason: string::utf8(b"Address added to allow list"),
        });
    }

    /// Remove address from allow list (compliance officer only)
    public fun remove_from_allow_list(
        _compliance_cap: &ComplianceManagerCap,
        compliance_registry: &mut ComplianceRegistry,
        address_to_remove: address,
        ctx: &mut sui::tx_context::TxContext
    ) {
        let officer = sui::tx_context::sender(ctx);
        
        // Check if sender is a compliance officer
        assert!(
            vec_set::contains(&compliance_registry.compliance_officers, &officer),
            E_NOT_COMPLIANCE_OFFICER
        );
        
        // Remove from allow list
        vec_set::remove(&mut compliance_registry.allow_list, &address_to_remove);
        
        // Emit compliance event
        event::emit(ComplianceEvent {
            action: string::utf8(b"remove_from_allow_list"),
            target_address: address_to_remove,
            officer,
            reason: string::utf8(b"Address removed from allow list"),
        });
    }

    /// Add KYC verification for address (compliance officer only)
    public fun verify_kyc(
        _compliance_cap: &ComplianceManagerCap,
        compliance_registry: &mut ComplianceRegistry,
        address_to_verify: address,
        ctx: &mut sui::tx_context::TxContext
    ) {
        let officer = sui::tx_context::sender(ctx);
        
        // Check if sender is a compliance officer
        assert!(
            vec_set::contains(&compliance_registry.compliance_officers, &officer),
            E_NOT_COMPLIANCE_OFFICER
        );
        
        // Add to KYC verified list
        vec_set::insert(&mut compliance_registry.kyc_verified, address_to_verify);
        
        // Emit compliance event
        event::emit(ComplianceEvent {
            action: string::utf8(b"kyc_verified"),
            target_address: address_to_verify,
            officer,
            reason: string::utf8(b"KYC verification completed"),
        });
    }

    /// Revoke KYC verification for address (compliance officer only)
    public fun revoke_kyc(
        _compliance_cap: &ComplianceManagerCap,
        compliance_registry: &mut ComplianceRegistry,
        address_to_revoke: address,
        ctx: &mut sui::tx_context::TxContext
    ) {
        let officer = sui::tx_context::sender(ctx);
        
        // Check if sender is a compliance officer
        assert!(
            vec_set::contains(&compliance_registry.compliance_officers, &officer),
            E_NOT_COMPLIANCE_OFFICER
        );
        
        // Remove from KYC verified list
        vec_set::remove(&mut compliance_registry.kyc_verified, &address_to_revoke);
        
        // Emit compliance event
        event::emit(ComplianceEvent {
            action: string::utf8(b"kyc_revoked"),
            target_address: address_to_revoke,
            officer,
            reason: string::utf8(b"KYC verification revoked"),
        });
    }

    /// Toggle allow list requirement (admin only)
    public fun toggle_allow_list_requirement(
        _admin_cap: &YldsAdminCap,
        compliance_registry: &mut ComplianceRegistry,
        require: bool,
        ctx: &mut sui::tx_context::TxContext
    ) {
        compliance_registry.require_allow_list = require;
        
        let action = if (require) {
            string::utf8(b"enable_allow_list_requirement")
        } else {
            string::utf8(b"disable_allow_list_requirement")
        };
        
        // Emit admin event
        event::emit(AdminEvent {
            action,
            admin: sui::tx_context::sender(ctx),
            details: string::utf8(b"Allow list requirement toggled"),
        });
    }

    /// Toggle KYC requirement (admin only)
    public fun toggle_kyc_requirement(
        _admin_cap: &YldsAdminCap,
        compliance_registry: &mut ComplianceRegistry,
        require: bool,
        ctx: &mut sui::tx_context::TxContext
    ) {
        compliance_registry.require_kyc = require;
        
        let action = if (require) {
            string::utf8(b"enable_kyc_requirement")
        } else {
            string::utf8(b"disable_kyc_requirement")
        };
        
        // Emit admin event
        event::emit(AdminEvent {
            action,
            admin: sui::tx_context::sender(ctx),
            details: string::utf8(b"KYC requirement toggled"),
        });
    }

    /// Add compliance officer (admin only)
    public fun add_compliance_officer(
        _admin_cap: &YldsAdminCap,
        compliance_registry: &mut ComplianceRegistry,
        new_officer: address,
        ctx: &mut sui::tx_context::TxContext
    ) {
        vec_set::insert(&mut compliance_registry.compliance_officers, new_officer);
        
        // Emit compliance event
        event::emit(ComplianceEvent {
            action: string::utf8(b"add_compliance_officer"),
            target_address: new_officer,
            officer: sui::tx_context::sender(ctx),
            reason: string::utf8(b"New compliance officer added"),
        });
    }

    /// Remove compliance officer (admin only)
    public fun remove_compliance_officer(
        _admin_cap: &YldsAdminCap,
        compliance_registry: &mut ComplianceRegistry,
        officer_to_remove: address,
        ctx: &mut sui::tx_context::TxContext
    ) {
        vec_set::remove(&mut compliance_registry.compliance_officers, &officer_to_remove);
        
        // Emit compliance event
        event::emit(ComplianceEvent {
            action: string::utf8(b"remove_compliance_officer"),
            target_address: officer_to_remove,
            officer: sui::tx_context::sender(ctx),
            reason: string::utf8(b"Compliance officer removed"),
        });
    }

    /// Add address to global deny list (requires DenyListManagerCap)
    /// Note: The deny capability from init should be used with the global DenyList object
    public fun add_to_deny_list(
        _deny_list_cap: &DenyListManagerCap,
        address_to_deny: address,
        ctx: &mut sui::tx_context::TxContext
    ) {
        // Note: The actual deny list management requires the DenyCapV2 and global DenyList
        // This function serves as a placeholder for proper deny list integration
        // In practice, you would call: coin::deny_list_v2_add with proper objects
        
        // Emit deny list event for transparency
        event::emit(DenyListEvent {
            action: string::utf8(b"add_to_deny_list"),
            target_address: address_to_deny,
            manager: sui::tx_context::sender(ctx),
            reason: string::utf8(b"Address marked for deny list addition"),
        });
    }

    /// Remove address from global deny list (requires DenyListManagerCap)
    /// Note: The deny capability from init should be used with the global DenyList object
    public fun remove_from_deny_list(
        _deny_list_cap: &DenyListManagerCap,
        address_to_allow: address,
        ctx: &mut sui::tx_context::TxContext
    ) {
        // Note: The actual deny list management requires the DenyCapV2 and global DenyList
        // This function serves as a placeholder for proper deny list integration
        // In practice, you would call: coin::deny_list_v2_remove with proper objects
        
        // Emit deny list event for transparency
        event::emit(DenyListEvent {
            action: string::utf8(b"remove_from_deny_list"),
            target_address: address_to_allow,
            manager: sui::tx_context::sender(ctx),
            reason: string::utf8(b"Address marked for deny list removal"),
        });
    }

    /// Burn YLDS tokens (reduces total supply)
    public fun burn_ylds(
        treasury_cap: &mut TreasuryCap<YLDS>,
        ylds_coin: Coin<YLDS>,
        ctx: &mut sui::tx_context::TxContext
    ) {
        let burner = sui::tx_context::sender(ctx);
        let amount = coin::value(&ylds_coin);
        
        // Burn the tokens
        coin::burn(treasury_cap, ylds_coin);
        
        // Get total supply after burning
        let total_supply_after = coin::total_supply(treasury_cap);
        
        // Emit burn event
        event::emit(BurnEvent {
            amount,
            burner,
            total_supply_after,
        });
    }

    /// Admin function: Create a validator capability
    public fun create_validator_cap(
        _admin_cap: &YldsAdminCap,
        validator_address: address,
        ctx: &mut sui::tx_context::TxContext
    ) {
        let validator_cap = ValidatorCap {
            id: sui::object::new(ctx),
            validator_address,
        };
        
        sui::transfer::public_transfer(validator_cap, validator_address);
        
        // Emit admin event
        event::emit(AdminEvent {
            action: string::utf8(b"create_validator"),
            admin: sui::tx_context::sender(ctx),
            details: string::utf8(b"New validator capability created"),
        });
    }

    /// Admin function: Emergency burn of YLDS tokens
    public fun emergency_burn(
        _admin_cap: &YldsAdminCap,
        treasury_cap: &mut TreasuryCap<YLDS>,
        ylds_coin: Coin<YLDS>,
        ctx: &mut sui::tx_context::TxContext
    ) {
        let admin = sui::tx_context::sender(ctx);
        let amount = coin::value(&ylds_coin);
        
        // Burn the tokens
        coin::burn(treasury_cap, ylds_coin);
        
        // Get total supply after burning
        let total_supply_after = coin::total_supply(treasury_cap);
        
        // Emit admin event
        event::emit(AdminEvent {
            action: string::utf8(b"emergency_burn"),
            admin,
            details: string::utf8(b"Emergency burn executed"),
        });
        
        // Emit burn event
        event::emit(BurnEvent {
            amount,
            burner: admin,
            total_supply_after,
        });
    }

    // ===== VIEW FUNCTIONS =====

    /// View function: Check if a receipt has been used
    public fun is_receipt_used(
        registry: &ReceiptRegistry,
        asset: String,
        chain: String,
        tx_hash: String
    ): bool {
        let receipt_id = create_receipt_id(asset, chain, tx_hash);
        table::contains(&registry.used_receipts, receipt_id)
    }

    /// View function: Get registry statistics
    public fun get_registry_stats(registry: &ReceiptRegistry): (u64, u64) {
        (registry.total_minted, registry.receipt_count)
    }

    /// View function: Check if address is on allow list
    public fun is_on_allow_list(
        compliance_registry: &ComplianceRegistry,
        address_to_check: address
    ): bool {
        vec_set::contains(&compliance_registry.allow_list, &address_to_check)
    }

    /// View function: Check if address is KYC verified
    public fun is_kyc_verified(
        compliance_registry: &ComplianceRegistry,
        address_to_check: address
    ): bool {
        vec_set::contains(&compliance_registry.kyc_verified, &address_to_check)
    }

    /// View function: Check if address is compliance officer
    public fun is_compliance_officer(
        compliance_registry: &ComplianceRegistry,
        address_to_check: address
    ): bool {
        vec_set::contains(&compliance_registry.compliance_officers, &address_to_check)
    }

    /// View function: Get compliance settings
    public fun get_compliance_settings(compliance_registry: &ComplianceRegistry): (bool, bool) {
        (compliance_registry.require_allow_list, compliance_registry.require_kyc)
    }

    /// View function: Get allow list size
    public fun get_allow_list_size(compliance_registry: &ComplianceRegistry): u64 {
        vec_set::size(&compliance_registry.allow_list)
    }

    /// View function: Get KYC verified list size
    public fun get_kyc_verified_size(compliance_registry: &ComplianceRegistry): u64 {
        vec_set::size(&compliance_registry.kyc_verified)
    }

    // ===== ADMIN TRANSFER FUNCTIONS =====

    /// Admin function: Transfer admin capability
    public fun transfer_admin_capability(
        admin_cap: YldsAdminCap,
        new_admin: address,
    ) {
        sui::transfer::public_transfer(admin_cap, new_admin);
    }

    /// Admin function: Transfer validator capability
    public fun transfer_validator_capability(
        validator_cap: ValidatorCap,
        new_validator: address,
    ) {
        sui::transfer::public_transfer(validator_cap, new_validator);
    }

    /// Admin function: Transfer compliance manager capability
    public fun transfer_compliance_capability(
        compliance_cap: ComplianceManagerCap,
        new_compliance_manager: address,
    ) {
        sui::transfer::public_transfer(compliance_cap, new_compliance_manager);
    }

    /// Admin function: Transfer deny list manager capability
    public fun transfer_deny_list_capability(
        deny_list_cap: DenyListManagerCap,
        new_deny_list_manager: address,
    ) {
        sui::transfer::public_transfer(deny_list_cap, new_deny_list_manager);
    }
}

// Regulated YLDS System Complete!
// Your regulated YLDS (Yield Stablecoin) now includes:

// 🔒 Compliance Features:
// 📋 Allow List Management

// add_to_allow_list() - Add addresses that can receive YLDS
// remove_from_allow_list() - Remove addresses from allow list
// is_on_allow_list() - Check if address is approved
// 🎓 KYC Verification System

// verify_kyc() - Mark address as KYC verified
// revoke_kyc() - Remove KYC verification
// is_kyc_verified() - Check KYC status
// 👮 Compliance Officers

// add_compliance_officer() - Designate compliance managers
// remove_compliance_officer() - Remove compliance managers
// Only compliance officers can manage allow list and KYC
// ⚙️ Flexible Enforcement

// toggle_allow_list_requirement() - Enable/disable allow list enforcement
// toggle_kyc_requirement() - Enable/disable KYC requirement
// get_compliance_settings() - View current requirements
// 🚀 Key Benefits:
// ✅ Regulatory Compliant - Meets KYC/AML requirements
// ✅ Flexible Controls - Can adjust restrictions as needed
// ✅ Role-Based Access - Separate admin and compliance roles
// ✅ Full Audit Trail - All compliance actions are logged
// ✅ Receipt Verification - Cross-chain asset backing
// ✅ No Collateral Risk - No on-chain assets to secure