# nim-web3
# Copyright (c) 2019-2026 Status Research & Development GmbH
# Licensed under either of
#  * Apache License, version 2.0, ([LICENSE-APACHE](LICENSE-APACHE))
#  * MIT license ([LICENSE-MIT](LICENSE-MIT))
# at your option.
# This file may not be copied, modified, or distributed except according to
# those terms.

{.push raises: [].}

import
  std/tables,
  stint,
  ./primitives

from eth/common/blocks import Withdrawal
from eth/common/transactions import
  AccessPair,
  Authorization

export
  tables,
  primitives,
  AccessPair,
  Authorization,
  Withdrawal

type
  SyncObject* = object
    startingBlock*: Quantity
    currentBlock*: Quantity
    highestBlock*: Quantity

  SyncingStatus* = object
    syncing*: bool
    syncObject*: SyncObject

  HistoricExtraData* = DynamicBytes[0, 4096]
    ## In the current specs, the maximum is 32, but historically this value was
    ## used as Clique metadata which is dynamic in lenght and exceeds 32 bytes.
    ## Since we still need to support syncing old blocks, we use this more relaxed
    ## setting. Downstream libraries that want to enforce the up-to-date limit are
    ## expected to do this on their own.

  TransactionArgs* = object
    `from`*: Opt[Address]    # (optional) The address the transaction is sent from.
    to*: Opt[Address]        # The address the transaction is directed to.
    gas*: Opt[Quantity]      # (optional) Integer of the gas provided for the transaction execution. eth_call consumes zero gas, but this parameter may be needed by some executions.
    gasPrice*: Opt[UInt256]  # (optional) Integer of the gasPrice used for each paid gas.
    maxFeePerGas*: Opt[UInt256]          # (optional) MaxFeePerGas is the maximum fee per gas offered, in wei.
    maxPriorityFeePerGas*: Opt[UInt256]  # (optional) MaxPriorityFeePerGas is the maximum miner tip per gas offered, in wei.
    value*: Opt[UInt256]     # (optional) Integer of the value sent with this transaction.
    nonce*: Opt[Quantity]    # (optional) integer of a nonce. This allows to overwrite your own pending transactions that use the same nonce

    # We accept "data" and "input" for backwards-compatibility reasons.
    # "input" is the newer name and should be preferred by clients.
    # Issue detail: https://github.com/ethereum/go-ethereum/issues/15628
    data*: Opt[seq[byte]]    # (optional) Hash of the method signature and encoded parameters. For details see Ethereum Contract ABI.
    input*: Opt[seq[byte]]

    # Introduced by EIP-2930.
    accessList*: Opt[seq[AccessPair]]
    chainId*: Opt[UInt256]

    # EIP-4844
    maxFeePerBlobGas*: Opt[UInt256]
    blobVersionedHashes*: Opt[seq[Hash32]]

    # EIP-4844 blob sidecars
    blobs*: Opt[seq[Blob]]
    commitments*: Opt[seq[KzgCommitment]]
    proofs*: Opt[seq[KzgProof]]

    # EIP-7702
    authorizationList*: Opt[seq[Authorization]]

    # EIP-8141
    frames*: Opt[seq[TransactionFrameObject]]
    nonceKeys*: Opt[seq[UInt256]]
    maxFee*: Opt[UInt256]

  ## A block header object
  BlockHeader* = ref object
    number*: Quantity
    hash*: Hash32
    parentHash*: Hash32
    sha3Uncles*: Hash32
    logsBloom*: Bytes256
    transactionsRoot*: Hash32
    stateRoot*: Hash32
    receiptsRoot*: Hash32
    miner*: Address
    difficulty*: UInt256
    extraData*: HistoricExtraData
    gasLimit*: Quantity
    gasUsed*: Quantity
    timestamp*: Quantity
    nonce*: Bytes8
    mixHash*: Hash32
    baseFeePerGas*: Opt[UInt256]         # EIP-1559
    withdrawalsRoot*: Opt[Hash32]        # EIP-4895
    blobGasUsed*: Opt[Quantity]          # EIP-4844
    excessBlobGas*: Opt[Quantity]        # EIP-4844
    parentBeaconBlockRoot*: Opt[Hash32]  # EIP-4788
    requestsHash*: Opt[Hash32]           # EIP-7685
    blockAccessListHash*: Opt[Hash32]    # EIP-7928
    slotNumber*: Opt[uint64]             # EIP-7843

  ## A block object, or null when no block was found
  BlockObject* = ref object
    number*: Quantity                        # the block number. null when its pending block.
    hash*: Hash32                            # hash of the block. null when its pending block.
    parentHash*: Hash32                      # hash of the parent block.
    sha3Uncles*: Hash32                      # SHA3 of the uncles data in the block.
    logsBloom*: Bytes256                     # the bloom filter for the logs of the block. null when its pending block.
    transactionsRoot*: Hash32                # the root of the transaction trie of the block.
    stateRoot*: Hash32                       # the root of the final state trie of the block.
    receiptsRoot*: Hash32                    # the root of the receipts trie of the block.
    miner*: Address                          # the address of the beneficiary to whom the mining rewards were given.
    difficulty*: UInt256                     # integer of the difficulty for this block.
    extraData*: HistoricExtraData            # the "extra data" field of this block.
    gasLimit*: Quantity                      # the maximum gas allowed in this block.
    gasUsed*: Quantity                       # the total used gas by all transactions in this block.
    timestamp*: Quantity                     # the unix timestamp for when the block was collated.
    nonce*: Opt[Bytes8]
    mixHash*: Hash32                         # hash of the generated proof-of-work. null when its pending block.
    size*: Quantity                          # integer the size of this block in bytes.
    totalDifficulty*: Opt[UInt256]           # integer of the total difficulty of the chain until this block.
    transactions*: seq[TxOrHash]             # list of transaction objects, or 32 Bytes transaction hashes depending on the last given parameter.
    uncles*: seq[Hash32]                     # list of uncle hashes.
    baseFeePerGas*: Opt[UInt256]             # EIP-1559
    withdrawals*: Opt[seq[Withdrawal]]       # EIP-4895
    withdrawalsRoot*: Opt[Hash32]            # EIP-4895
    blobGasUsed*: Opt[Quantity]              # EIP-4844
    excessBlobGas*: Opt[Quantity]            # EIP-4844
    parentBeaconBlockRoot*: Opt[Hash32]      # EIP-4788
    requestsHash*: Opt[Hash32]               # EIP-7685
    blockAccessListHash*: Opt[Hash32]        # EIP-7928
    slotNumber*: Opt[uint64]                 # EIP-7843

  TxOrHashKind* = enum
    tohHash
    tohTx

  TxOrHash* = object
    case kind*: TxOrHashKind
    of tohHash:
      hash*: Hash32
    of tohTx:
      tx*: TransactionObject

  AccessListResult* = object
    accessList*: seq[AccessPair]
    error*: Opt[string]
    gasUsed*: Quantity

  TransactionObject* = ref object                 # A transaction object, or null when no transaction was found:
    hash*: Hash32                                 # hash of the transaction.
    nonce*: Quantity                              # the number of transactions made by the sender prior to this one.
    blockHash*: Opt[Hash32]                       # hash of the block where this transaction was in. null when its pending.
    blockNumber*: Opt[Quantity]                   # block number where this transaction was in. null when its pending.
    blockTimestamp*: Opt[Quantity]                # the block timestamp where this transaction was in.
    transactionIndex*: Opt[Quantity]              # integer of the transactions index position in the block. null when its pending.
    `from`*: Address                              # address of the sender.
    to*: Opt[Address]                             # address of the receiver. null when its a contract creation transaction.
    value*: UInt256                               # value transferred in Wei.
    gasPrice*: UInt256                            # gas price provided by the sender in Wei.
    gas*: Quantity                                # gas provided by the sender.
    input*: seq[byte]                             # the data send along with the transaction.
    v*: Quantity                                  # ECDSA recovery id
    r*: UInt256                                   # ECDSA signature r
    s*: UInt256                                   # ECDSA signature s
    yParity*: Opt[Quantity]                       # ECDSA y parity, none for Legacy, same as v for >= Tx2930
    `type`*: Opt[Quantity]                        # EIP-2718, with 0x0 for Legacy
    chainId*: Opt[UInt256]                        # EIP-155
    accessList*: Opt[seq[AccessPair]]             # EIP-2930
    maxFeePerGas*: Opt[UInt256]                   # EIP-1559
    maxPriorityFeePerGas*: Opt[UInt256]           # EIP-1559
    maxFeePerBlobGas*: Opt[UInt256]               # EIP-4844
    blobVersionedHashes*: Opt[seq[VersionedHash]] # EIP-4844
    authorizationList*: Opt[seq[Authorization]]   # EIP-7702
    frames*: Opt[seq[TransactionFrameObject]]     # EIP-8141
    nonceKeys*: Opt[seq[UInt256]]                 # EIP-8141
    maxFee*: Opt[UInt256]                         # EIP-8141

  ReceiptObject* = ref object        # A transaction receipt object, or null when no receipt was found:
    transactionHash*: Hash32         # hash of the transaction.
    transactionIndex*: Quantity      # integer of the transactions index position in the block.
    blockHash*: Hash32               # hash of the block where this transaction was in.
    blockNumber*: Quantity           # block number where this transaction was in.
    `from`*: Address                 # address of the sender.
    to*: Opt[Address]                # address of the receiver. null when its a contract creation transaction.
    cumulativeGasUsed*: Quantity     # the total amount of gas used when this transaction was executed in the block.
    effectiveGasPrice*: UInt256      # The sum of the base fee and tip paid per unit of gas.
    gasUsed*: Quantity               # the amount of gas used by this specific transaction alone.
    contractAddress*: Opt[Address]   # the contract address created, if the transaction was a contract creation, otherwise null.
    logs*: seq[LogObject]            # list of log objects, which this transaction generated.
    logsBloom*: Bytes256             # bloom filter for light clients to quickly retrieve related logs.
    `type`*: Opt[Quantity]           # integer of the transaction type, 0x0 for legacy transactions, 0x1 for access list types, 0x2 for dynamic fees.
    root*: Opt[Hash32]               # 32 bytes of post-transaction stateroot (pre Byzantium)
    status*: Opt[Quantity]           # either 1 (success) or 0 (failure)
    blobGasUsed*: Opt[Quantity]      # uint64
    blobGasPrice*: Opt[UInt256]      # UInt256
    payer*: Opt[Address]
    frameReceipts*: Opt[seq[FrameReceiptObject]]

  SingleOrListKind* = enum
    slkNull
    slkSingle
    slkList

  SingleOrList*[T] = object
    case kind*: SingleOrListKind
    of slkSingle: single*: T
    of slkList: list*: seq[T]
    of slkNull: discard

  TopicOrList* = SingleOrList[Bytes32]
  AddressOrList* = SingleOrList[Address]

  FilterOptions* = object
    fromBlock*: Opt[RtBlockIdentifier] # (optional, default: "latest") integer block number, or "latest" for the last mined block or "pending", "earliest" for not yet mined transactions.
    toBlock*: Opt[RtBlockIdentifier]   # (optional, default: "latest") integer block number, or "latest" for the last mined block or "pending", "earliest" for not yet mined transactions.
    address*: AddressOrList            # (optional) contract address or a list of addresses from which logs should originate.
    topics*: seq[TopicOrList]          # (optional) list of DATA topics. Topics are order-dependent. Each topic can also be a list of DATA with "or" options.
    blockHash*: Opt[Hash32]            # (optional) hash of the block. If its present, fromBlock and toBlock, should be none. Introduced in EIP234

  LogObject* = object
    removed*: bool                   # true when the log was removed, due to a chain reorganization. false if its a valid log.
    logIndex*: Opt[Quantity]         # integer of the log index position in the block. null when its pending log.
    transactionIndex*: Opt[Quantity] # integer of the transactions index position log was created from. null when its pending log.
    transactionHash*: Opt[Hash32]    # hash of the transactions this log was created from. null when its pending log.
    blockHash*: Opt[Hash32]          # hash of the block where this log was in. null when its pending. null when its pending log.
    blockNumber*: Opt[Quantity]      # the block number where this log was in. null when its pending. null when its pending log.
    blockTimestamp*: Opt[Quantity]   # the block timestamp where this log was in.
    address*: Address                # address from which this log originated.
    data*: seq[byte]                 # contains one or more 32 Bytes non-indexed arguments of the log.
    topics*: seq[Bytes32]            # array of 0 to 4 32 Bytes DATA of indexed log arguments.
                                     # (In solidity: The first topic is the hash of the signature of the event.
                                     # (e.g. Deposit(address,bytes32,uint256)), except you declared the event with the anonymous specifier.)

  TransactionFrameObject* = object
    ## EIP-8141 frame
    # TODO: use uint8 for mode and flags once the hex readers reject values
    # that do not fit their type, instead of truncating them.
    mode*: Quantity
      ## DEFAULT (0x0), VERIFY (0x1), SENDER (0x2), or PROOF (0x3). Proof
      ## frames precede all other frames.
    flags*: Quantity
      ## Approval scope occupies bits 0 and 1. Bit 2 joins this frame to the
      ## next atomic batch member; approval scope must then be zero. Must be
      ## zero for PROOF frames.
    target*: Opt[Address]
      ## Address of the call target, or the verifier of a PROOF frame. Omitted
      ## or null to use the transaction sender.
    executionGas*: Quantity
      ## Maximum execution gas available to the frame. A PROOF frame is charged
      ## its full limit.
    stateGas*: Quantity
      ## Maximum state gas available to the frame. Must be zero for PROOF
      ## frames.
    value*: UInt256
      ## Amount in wei transferred from the sender. Must be zero outside SENDER
      ## mode.
    data*: seq[byte]
      ## Calldata of the frame, or the claim and proof of a PROOF frame.

  FrameReceiptObject* = object
    ## The result of a single frame of a frame transaction as defined by
    ## EIP-8141, including a PROOF frame.
    status*: Quantity
      ## 1 on execution success, 0 on failure, and 2 when skipped because an
      ## atomic batch failed. Executed frames retain their status when a later
      ## frame causes batch rollback.
    gasUsed*: Quantity
      ## The sum of executionGasUsed and stateGasUsed. Excludes intrinsic costs
      ## and transaction-level refunds and calldata floor adjustments.
    executionGasUsed*: Quantity
      ## Execution gas consumed by this frame before transaction-level refunds.
      ## Zero for skipped frames.
    stateGasUsed*: Quantity
      ## Final state gas attributed to this frame after all transaction refills
      ## and rollbacks. Zero for reverted, rolled-back, or skipped frames.
    logs*: seq[LogObject]
      ## Surviving logs in emission order. Empty for reverted, rolled-back, or
      ## skipped frames. Logs retain their block-global indexes.

  RlpEncodedBytes* = distinct seq[byte]

  StorageProof* = object
    key*: UInt256
    value*: UInt256
    proof*: seq[RlpEncodedBytes]

  ProofResponse* = object
    ## https://github.com/ethereum/execution-apis/blob/v1.0.0-beta.4/src/schemas/state.yaml#L1

    address*: Address
    accountProof*: seq[RlpEncodedBytes]
    balance*: UInt256
    codeHash*: Hash32
    nonce*: Quantity
    storageHash*: Hash32
    storageProof*: seq[StorageProof]

  BlockIdentifier* = string | RtBlockIdentifier

  BlockIdentifierKind* = enum
    bidNumber
    bidAlias
    bidHash

  RtBlockIdentifier* = object
    case kind*: BlockIdentifierKind
    of bidNumber:
      number*: Quantity
    of bidAlias:
      alias*: string
    of bidHash:
      hash*: Hash32
      requireCanonical*: bool

  FeeHistoryReward* = seq[UInt256]

  # https://github.com/ethereum/execution-apis/blob/90a46e9137c89d58e818e62fa33a0347bba50085/src/eth/fee_market.yaml#L50
  FeeHistoryResult* = object
    oldestBlock*: Quantity
    baseFeePerGas*: seq[UInt256]
    baseFeePerBlobGas*: seq[UInt256]
    gasUsedRatio*: seq[float64]
    blobGasUsedRatio*: seq[float64]
    reward*: Opt[seq[FeeHistoryReward]]

  BlobScheduleObject* = object
    baseFeeUpdateFraction*: Number
    max*: Number
    target*: Number

  PrecompilePair* = object
    address*: Address
    name*: string

  SystemContractPair* = object
    name*: string
    address*: Address

  ConfigObject* = object
    activationTime*: Number
    blobSchedule*: BlobScheduleObject
    chainId*: UInt256
    forkId*: Bytes4
    precompiles*: seq[PrecompilePair]
    systemContracts*: seq[SystemContractPair]

  EthConfigObject* = ref object
    current*: ConfigObject
    next*: Opt[ConfigObject]
    last*: Opt[ConfigObject]

  StorageObject* = object
    address*: Address
    data*: seq[Bytes32]

  StorageValuesRequest* = object
    list*: seq[StorageObject]

  StorageValuesResponse* = StorageValuesRequest

  # OverrideAccount specifies the state of an account to be overridden.
  OverrideAccount* = object
    # Nonce sets nonce of the account. Note: the nonce override will only
    # be applied when it is set to a non-zero value.
    nonce*: uint64

    # Code sets the contract code. The override will be applied
    # when the code is non-nil, i.e. setting empty code is possible
    # using an empty slice.
    code*: seq[byte]

    # Balance sets the account balance.
    balance*: UInt256

    # State sets the complete storage. The override will be applied
    # when the given map is non-nil. Using an empty map wipes the
    # entire contract storage during the call.
    state*: Table[Hash32, Hash32]

    # StateDiff allows overriding individual storage slots.
    stateDiff*: Table[Hash32, Hash32]

  # BlockOverrides specifies the set of header fields to override.
  BlockOverrides* = object
    # Number overrides the block number.
    number*: uint64

    # Time overrides the block timestamp. Time is applied only when
    # it is non-zero.
    time*: uint64

    # GasLimit overrides the block gas limit. GasLimit is applied only when
    # it is non-zero.
    gasLimit*: uint64

    # Fee recipient overrides the block coinbase. Fee recipient is applied only when
    # it is different from the zero address.
    feeRecipient*: Address

    # Random overrides the block extra data which feeds into the RANDOM opcode.
    # Random is applied only when it is a non-zero hash.
    prevRandao*: Hash32

    # BaseFee overrides the block base fee.
    baseFeePerGas*: UInt256

  BlockStateCall* = object
    # An object to override block-level parameters
    blockOverrides*: Opt[BlockOverrides]

    # An object to override account states
    stateOverrides*: OverrideAccount

    # Array of transaction call objects
    calls*: seq[TransactionArgs]

  SimulationRequest* = object
    # Array of block state call objects
    blockStateCalls*: seq[BlockStateCall]

    # A boolean indicating whether to perform validation checks
    validation*: bool

    # A boolean indicating whether to trace value transfers
    traceTransfers*: bool

    returnFullTransactions*: bool

  CallError* = object
    # An error status code
    code*: int

    # An error message
    message*: string

    # A data field containing error related information
    data*: string

  # SimulateCallResult is the result of a simulated call.
  SimulateCallResult* = object
    # Return data from the call in hexadecimal
    returnData*: seq[byte]

    # Array of logs generated during the call
    logs*: seq[LogObject]

    # Amount of gas used in hexadecimal
    gasUsed*: uint64

    # Status code of the call in hexadecimal
    status*: uint64

    # An object array containing error information
    error*: CallError

  SimulateBlockResult* = object
    extraData*: Bytes32
    gasLimit*: uint64
    gasUsed*: uint64
    hash*: Hash32
    logsBloom*: Bytes256
    miner*: Address
    mixHash*: Hash32
    nonce*: uint64
    number*: uint64
    parentHash*: Hash32
    receiptsRoot*: Hash32
    sha3Uncles*: Hash32
    size*: uint64
    stateRoot*: Hash32
    timestamp*: uint64
    transactions*: seq[TransactionObject]
    transactionsRoot*: Hash32
    baseFeePerGas*: Opt[uint64]
    withdrawals*: Opt[seq[Withdrawal]]
    withdrawalsRoot*: Opt[Hash32]
    blobGasUsed*: Opt[uint64]
    excessBlobGas*: Opt[uint64]
    parentBeaconBlockRoot*: Opt[Hash32]
    requestsHash*: Opt[Hash32]
    slotNumber*: Opt[uint64]
    calls*: seq[SimulateCallResult]

func blockId*(n: uint64): RtBlockIdentifier =
  RtBlockIdentifier(kind: bidNumber, number: Quantity n)

func blockId*(n: Quantity): RtBlockIdentifier =
  RtBlockIdentifier(kind: bidNumber, number: n)

func blockId*(b: BlockObject): RtBlockIdentifier =
  RtBlockIdentifier(kind: bidNumber, number: b.number)

func blockId*(a: string): RtBlockIdentifier =
  RtBlockIdentifier(kind: bidAlias, alias: a)

func txOrHash*(hash: Hash32): TxOrHash =
  TxOrHash(kind: tohHash, hash: hash)

func txOrHash*(tx: TransactionObject): TxOrHash =
  TxOrHash(kind: tohTx, tx: tx)

proc `source=`*(c: var TransactionArgs, a: Opt[Address]) =
  c.`from` = a

func source*(c: TransactionArgs): Opt[Address] =
  c.`from`

template `==`*(a, b: RlpEncodedBytes): bool =
  distinctBase(a) == distinctBase(b)

func payload*(args: TransactionArgs): seq[byte] =
  # Retrieves the transaction calldata. `input` field is preferred.
  if args.input.isSome:
    return args.input.get
  if args.data.isSome:
    return args.data.get

func isEIP4844*(args: TransactionArgs): bool =
  args.maxFeePerBlobGas.isSome or args.blobVersionedHashes.isSome

# Backwards compatibility

type
  Topic* {.deprecated.} = Bytes32
