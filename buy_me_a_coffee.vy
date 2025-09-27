#pragma version 0.4.0

'''@license MIT
@author P3N5IVE
@title Buy Me A Coffee!
Get funds from users
@notice Simple Contract To Withdraw Funds,Set a minimum funding value in USD
'''


interface AggregatorV3Interface:
    def decimals() -> uint8: view
    def description() -> String[1000]: view
    def version() -> uint256: view
    def latestAnswer() -> int256: view

#constants and immutables
MINIMUM_USD: public(constant(uint256)) = as_wei_value(5, "ether")
PRICE_FEED: public(immutable(AggregatorV3Interface)) # Sepoila: 0x694AA1769357215DE4FAC081bf1f309aDC325306
OWNER: public(immutable(address))
PRECISION: constant(uint256) = 1 * (10 ** 18)

# Storage
funders: public(DynArray[address, 1000])
funder_to_amount_funded: public(HashMap[address, uint256])


# Keep track of who sent us Eth
# How much they sent us

# With Constants: 	263719 gas
@deploy
def __init__(price_feed_address: address):
    PRICE_FEED = AggregatorV3Interface(price_feed_address)
    OWNER = msg.sender

@external
@payable
def fund():
    self._fund()

@internal
@payable
def _fund():
    
    """
    Allow anyone to send $ to this contract.

    Have a certain amount of $ be the minimum.

    How do we convert the ETH amount to dollar amount?
    """
    usd_value_of_eth: uint256 = self._get_eth_to_usd_rate(msg.value)
    assert usd_value_of_eth >= MINIMUM_USD, "You must spend more Eth!"
    self.funders.append(msg.sender)
    self.funder_to_amount_funded[msg.sender] += msg.value


@external
def Withdraw():
    '''
    Take the money out of the contract, that people sent via the fund function.
    
    How do we make sure only we can pull the money out?
    '''
    assert msg.sender == OWNER, "Not the contract owner!"
    # send(OWNER, self.balance)
    raw_call(OWNER, b"",value = self.balance)
    #resetting
    for funder: address in self.funders:
        self.funder_to_amount_funded[funder] = 0
    self.funders = []

@internal
@view
def _get_eth_to_usd_rate(eth_amount: uint256) -> uint256:
    # Address: 0x694AA1769357215DE4FAC081bf1f309aDC325306
    # ABI
    """
    Alice sent us 0.01 ETH for us to buy a coffee.
    Is that more or less than $5?
    """
    price: int256 = staticcall PRICE_FEED.latestAnswer() # 
    # 8 decimals
    # $3,021
    # eth_amount_in_usd
    eth_price: uint256 = (convert(price, uint256)) * (10 ** 10)

    # ETH
    # $ / ETH
    # $
    eth_amount_in_usd: uint256 = (eth_amount * eth_price) // PRECISION
    return eth_amount_in_usd


@external
@view
def get_eth_to_usd_rate(eth_amount: uint256) -> uint256:
    return self._get_eth_to_usd_rate(eth_amount)

@external
@payable
def __default__():
    self._fund()

# @external
# @view
# def get_price() -> int256:
#     # "Price feed object" is a result of the AggregatorV3Interface.
#     price_feed: AggregatorV3Interface = AggregatorV3Interface(0x694AA1769357215DE4FAC081bf1f309aDC325306)
#     return staticcall price_feed.latestAnswer()
