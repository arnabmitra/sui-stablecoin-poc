/*
/// Module: my_stablecoin
module my_stablecoin::my_stablecoin;
*/

// For Move coding conventions, see
// https://docs.sui.io/concepts/sui-move-concepts/conventions


module my_stablecoin::my_stablecoin {
    use sui::coin::{Self, Coin, TreasuryCap};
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

    /// Event emitted when USDC is deposited and stablecoin is minted
    public struct MintEvent has copy, drop {
        usdc_amount: u64,
        stablecoin_amount: u64,
        user: address,
        usdc_tx_digest: vector<u8>, // Store the USDC transaction hash
    }

    /// Event emitted when stablecoin is redeemed
    public struct RedeemEvent has copy, drop {
        stablecoin_amount: u64,
        user: address,
        original_usdc_tx_digest: vector<u8>, // Reference to original USDC deposit
    }

    /// Error codes
    const E_TX_ALREADY_USED: u64 = 1;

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
        
        // Make the metadata immutable
        sui::transfer::public_freeze_object(metadata);
        
        // Share the registry so it can be accessed by all users
        sui::transfer::share_object(registry);
        
        // Give the TreasuryCap to the publisher of this package
        sui::transfer::public_transfer(treasury, sui::tx_context::sender(ctx));
    }

    /// Deposits 1 USDC to mint 1 MY_STABLECOIN.
    public fun mint_from_usdc(
        treasury_cap: &mut TreasuryCap<MY_STABLECOIN>,
        registry: &mut UsedTxRegistry,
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

        // Transfer the USDC coin to the contract (in reality, you'd want a proper vault)
        // For now, we'll transfer it to the sender as a placeholder
        sui::transfer::public_transfer(usdc_coin, user);

        // Mint an equal amount of MY_STABLECOIN
        let new_coin = coin::mint(treasury_cap, amount, ctx);
        
        // Emit event to track the minting with USDC tx hash
        event::emit(MintEvent {
            usdc_amount: amount,
            stablecoin_amount: amount,
            user,
            usdc_tx_digest,
        });
        
        // Transfer the newly minted MY_STABLECOIN to the sender
        sui::transfer::public_transfer(new_coin, user);
    }

    /// Burns 1 MY_STABLECOIN to redeem 1 USDC.
    /// Note: This is a simplified implementation. In a real stablecoin system, 
    /// you would need a proper reserve mechanism and access to USDC treasury or vault.
    public fun redeem_for_usdc(
        treasury_cap: &mut TreasuryCap<MY_STABLECOIN>,
        my_stablecoin_coin: Coin<MY_STABLECOIN>,
        original_usdc_tx_digest: vector<u8>, // Reference to original USDC deposit
        ctx: &mut sui::tx_context::TxContext
    ) {
        // Get the value of the MY_STABLECOIN
        let amount = coin::value(&my_stablecoin_coin);
        let user = sui::tx_context::sender(ctx);

        // Burn the MY_STABLECOIN
        coin::burn(treasury_cap, my_stablecoin_coin);

        // Emit event to track the redemption
        event::emit(RedeemEvent {
            stablecoin_amount: amount,
            user,
            original_usdc_tx_digest,
        });

        // In a real implementation, you would:
        // 1. Have a vault containing USDC reserves
        // 2. Transfer the equivalent USDC amount from the vault to the user
        // 3. Implement proper access controls and governance
        
        // For now, this function only burns the stablecoin
        // The USDC redemption would need to be handled by a separate system
    }
}
