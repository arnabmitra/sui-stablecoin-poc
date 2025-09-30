/*
/// Module: my_stablecoin
module my_stablecoin::my_stablecoin;
*/

// For Move coding conventions, see
// https://docs.sui.io/concepts/sui-move-concepts/conventions


module my_stablecoin::my_stablecoin {
    use sui::coin::{Self, Coin, TreasuryCap};
    use sui::balance::{Self, Balance};
    use usdc::usdc::USDC;
    use sui::event;
    use sui::table::{Self, Table};

    /// The type identifier for your new stablecoin.
    public struct MY_STABLECOIN has drop {}

    /// Registry to track used USDC transaction hashes
    public struct UsedTxRegistry has key {
        id: sui::object::UID,
        used_hashes: Table<vector<u8>, bool>,
    }

    /// USDC Vault that actually holds the backing collateral
    public struct USDCVault has key {
        id: sui::object::UID,
        usdc_balance: Balance<USDC>,
        total_stablecoin_supply: u64,
    }

    /// Admin capability for vault management
    public struct VaultAdminCap has key, store {
        id: sui::object::UID,
    }

    /// Event emitted when USDC is deposited and stablecoin is minted
    public struct MintEvent has copy, drop {
        usdc_amount: u64,
        stablecoin_amount: u64,
        user: address,
        usdc_tx_digest: vector<u8>, // Store the USDC transaction hash
        vault_usdc_balance: u64, // Total USDC in vault after mint
    }

    /// Event emitted when stablecoin is redeemed
    public struct RedeemEvent has copy, drop {
        stablecoin_amount: u64,
        user: address,
        original_usdc_tx_digest: vector<u8>, // Reference to original USDC deposit
        vault_usdc_balance: u64, // Total USDC in vault after redeem
    }

    /// Event emitted for admin actions
    public struct AdminEvent has copy, drop {
        action: vector<u8>, // "emergency_withdraw", "transfer_admin", etc.
        admin: address,
        amount: u64, // relevant amount if applicable
    }

    /// Error codes
    const E_TX_ALREADY_USED: u64 = 1;
    const E_INSUFFICIENT_VAULT_BALANCE: u64 = 2;

    /// The module initializer. This function is called only once when the module is published.
    /// It creates the `TreasuryCap` for your stablecoin and transfers it to the publisher.
    fun init(_witness: MY_STABLECOIN, ctx: &mut sui::tx_context::TxContext) {
        let (treasury, metadata) = coin::create_currency(
            _witness,
            6, // 6 decimals, same as USDC
            b"MY_STABLECOIN",
            b"My Stablecoin",
            b"Custom USDC-backed stablecoin",
            option::none(),
            ctx
        );

        // Create the registry to track used USDC transaction hashes
        let registry = UsedTxRegistry {
            id: sui::object::new(ctx),
            used_hashes: table::new(ctx),
        };

        // Create the USDC vault to hold backing collateral
        let vault = USDCVault {
            id: sui::object::new(ctx),
            usdc_balance: balance::zero<USDC>(),
            total_stablecoin_supply: 0,
        };

        // Create admin capability for vault management
        let admin_cap = VaultAdminCap {
            id: sui::object::new(ctx),
        };
        
        // Make the metadata immutable
        sui::transfer::public_freeze_object(metadata);
        
        // Share the registry and vault so they can be accessed by all users
        sui::transfer::share_object(registry);
        sui::transfer::share_object(vault);
        
        // Give the TreasuryCap and AdminCap to the publisher of this package
        sui::transfer::public_transfer(treasury, sui::tx_context::sender(ctx));
        sui::transfer::public_transfer(admin_cap, sui::tx_context::sender(ctx));
    }

    /// Deposits USDC to mint MY_STABLECOIN. USDC is locked in vault as backing.
    public fun mint_from_usdc(
        treasury_cap: &mut TreasuryCap<MY_STABLECOIN>,
        registry: &mut UsedTxRegistry,
        vault: &mut USDCVault,
        usdc_coin: Coin<USDC>,
        usdc_tx_digest: vector<u8>, // USDC transaction hash to associate
        ctx: &mut sui::tx_context::TxContext
    ) {
        // Check if this USDC transaction hash has already been used
        assert!(!table::contains(&registry.used_hashes, usdc_tx_digest), E_TX_ALREADY_USED);
        
        // Mark this transaction hash as used
        table::add(&mut registry.used_hashes, usdc_tx_digest, true);
        
        // Ensure that the amount of USDC is sufficient
        assert!(coin::value(&usdc_coin) > 0, 0);

        // Get the value of the USDC coin
        let amount = coin::value(&usdc_coin);
        let user = sui::tx_context::sender(ctx);

        // CRITICAL: Lock USDC in vault (user loses USDC, gets stablecoin)
        let usdc_balance = coin::into_balance(usdc_coin);
        balance::join(&mut vault.usdc_balance, usdc_balance);
        vault.total_stablecoin_supply = vault.total_stablecoin_supply + amount;

        // Mint an equal amount of MY_STABLECOIN
        let new_coin = coin::mint(treasury_cap, amount, ctx);
        
        // Emit event to track the minting with vault status
        event::emit(MintEvent {
            usdc_amount: amount,
            stablecoin_amount: amount,
            user,
            usdc_tx_digest,
            vault_usdc_balance: balance::value(&vault.usdc_balance),
        });
        
        // Transfer the newly minted MY_STABLECOIN to the sender
        sui::transfer::public_transfer(new_coin, user);
    }

    /// Burns MY_STABLECOIN to redeem USDC from the vault.
    public fun redeem_for_usdc(
        treasury_cap: &mut TreasuryCap<MY_STABLECOIN>,
        vault: &mut USDCVault,
        my_stablecoin_coin: Coin<MY_STABLECOIN>,
        original_usdc_tx_digest: vector<u8>, // Reference to original USDC deposit
        ctx: &mut sui::tx_context::TxContext
    ) {
        // Get the value of the MY_STABLECOIN
        let amount = coin::value(&my_stablecoin_coin);
        let user = sui::tx_context::sender(ctx);

        // Ensure vault has enough USDC to redeem
        assert!(balance::value(&vault.usdc_balance) >= amount, E_INSUFFICIENT_VAULT_BALANCE);

        // Burn the MY_STABLECOIN
        coin::burn(treasury_cap, my_stablecoin_coin);

        // Release equivalent USDC from vault
        let usdc_balance = balance::split(&mut vault.usdc_balance, amount);
        let usdc_coin = coin::from_balance(usdc_balance, ctx);
        vault.total_stablecoin_supply = vault.total_stablecoin_supply - amount;

        // Emit event to track the redemption
        event::emit(RedeemEvent {
            stablecoin_amount: amount,
            user,
            original_usdc_tx_digest,
            vault_usdc_balance: balance::value(&vault.usdc_balance),
        });

        // Transfer the redeemed USDC to the user
        sui::transfer::public_transfer(usdc_coin, user);
    }

    /// Admin function: Emergency withdraw USDC from vault (use carefully!)
    public fun emergency_withdraw_usdc(
        _admin_cap: &VaultAdminCap,
        vault: &mut USDCVault,
        amount: u64,
        ctx: &mut sui::tx_context::TxContext
    ) {
        // Ensure vault has enough USDC
        assert!(balance::value(&vault.usdc_balance) >= amount, E_INSUFFICIENT_VAULT_BALANCE);

        let admin = sui::tx_context::sender(ctx);
        
        // Withdraw USDC from vault
        let usdc_balance = balance::split(&mut vault.usdc_balance, amount);
        let usdc_coin = coin::from_balance(usdc_balance, ctx);

        // Emit admin event for transparency
        event::emit(AdminEvent {
            action: b"emergency_withdraw",
            admin,
            amount,
        });

        // Transfer to admin
        sui::transfer::public_transfer(usdc_coin, admin);
    }

    /// Admin function: Check vault status
    public fun get_vault_status(vault: &USDCVault): (u64, u64) {
        (balance::value(&vault.usdc_balance), vault.total_stablecoin_supply)
    }

    /// Admin function: Transfer admin capability
    public fun transfer_admin_capability(
        admin_cap: VaultAdminCap,
        new_admin: address,
    ) {
        sui::transfer::public_transfer(admin_cap, new_admin);
    }
}
